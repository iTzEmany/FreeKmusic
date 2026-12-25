//! Band levels over time, for the bars around the cover.
use anyhow::{bail, Context, Result};
use std::fs::File;
use symphonia::core::codecs::audio::AudioDecoderOptions;
use symphonia::core::errors::Error as SymError;
use symphonia::core::formats::probe::Hint;
use symphonia::core::formats::{FormatOptions, TrackType};
use symphonia::core::io::MediaSourceStream;
use symphonia::core::meta::MetadataOptions;

/// Counted on the decoded samples: a header may state no duration, or a false one.
const MAX_SECS: u64 = 30 * 60;
const WINDOW: usize = 2048;
const LOW_HZ: f32 = 40.0;
const HIGH_HZ: f32 = 16_000.0;
/// Levels this far below the track's ceiling are 0.
const RANGE_DB: f32 = 60.0;
/// Lowest ceiling (dBFS): a silent track is not amplified into noise.
const MIN_CEIL_DB: f32 = -60.0;

pub struct Spectrum {
    pub bands: u8,
    pub fps: u8,
    /// Row-major (frame, band), band 0 = lowest.
    pub frames: Vec<u8>,
    pub duration_ms: u32,
}

/// Levels of `bands` log-spaced bands (40 Hz - 16 kHz), `fps` times a second.
/// Opus/WebM, unreadable or empty files and files over 30 minutes return an error.
pub fn spectrum(path: String, bands: u8, fps: u8) -> Result<Spectrum> {
    if !(1..=64).contains(&bands) || !(1..=30).contains(&fps) {
        bail!("bands must be 1..=64 and fps 1..=30, got {bands} and {fps}");
    }
    let mut file = File::open(&path).with_context(|| format!("cannot open {path}"))?;
    let off = id3v2_len(&mut file)?;
    let mss = MediaSourceStream::new(Box::new(FromOffset { file, off }), Default::default());
    let mut hint = Hint::new();
    if let Some(ext) = std::path::Path::new(&path).extension().and_then(|e| e.to_str()) {
        hint.with_extension(ext);
    }
    let mut format = symphonia::default::get_probe()
        .probe(&hint, mss, FormatOptions::default(), MetadataOptions::default())
        .context("unsupported or unreadable audio format")?;
    let track = format.default_track(TrackType::Audio).context("no audio track")?;
    let params = track
        .codec_params
        .as_ref()
        .and_then(|p| p.audio())
        .context("no audio parameters")?
        .clone();
    let mut decoder = symphonia::default::get_codecs()
        .make_audio_decoder(&params, &AudioDecoderOptions::default())
        .context("unsupported audio codec (Opus/WebM are not supported)")?;
    let track_id = track.id;
    let time_base = track.time_base;

    let mut timeline = Timeline::new(bands, fps, params.sample_rate.unwrap_or(0));
    let mut buf: Vec<f32> = Vec::new();
    let mut decoded = false;

    loop {
        let mut packet = match format.next_packet() {
            Ok(Some(p)) => p,
            Ok(None) => break,
            Err(SymError::IoError(e)) if e.kind() == std::io::ErrorKind::UnexpectedEof => break,
            Err(e) => bail!("read error: {e}"),
        };
        if packet.track_id != track_id {
            continue;
        }
        // An MP3 without a Xing tag has a guessed length, and packets past the guess are
        // marked to be trimmed away whole.
        let trim_end = std::mem::take(&mut packet.trim_end);
        let mut result = decoder.decode(&packet).map(drop);
        // The MP3 decoder keeps its first channels and rate: a change needs a new one.
        if matches!(result, Err(SymError::DecodeError(m)) if m.contains("signal spec")) {
            decoder = symphonia::default::get_codecs()
                .make_audio_decoder(&params, &AudioDecoderOptions::default())?;
            result = decoder.decode(&packet).map(drop);
        }
        match result {
            Ok(()) => {}
            Err(SymError::DecodeError(_)) => {
                // Silence in its place, so that what follows stays on time.
                if let Some(tb) = time_base {
                    let ticks = u128::from(packet.dur.get()) + u128::from(trim_end.get());
                    let samples = ticks * u128::from(tb.numer.get()) * u128::from(timeline.rate)
                        / u128::from(tb.denom.get());
                    timeline.silence(u64::try_from(samples).unwrap_or(u64::MAX))?;
                }
                continue;
            }
            Err(e) => bail!("decode error: {e}"),
        }
        let audio = decoder.last_decoded();
        let channels = audio.spec().channels().count();
        let rate = u64::from(audio.spec().rate());
        if rate == 0 || channels == 0 {
            continue;
        }
        if timeline.total == 0 {
            timeline.rate = rate;
        }
        decoded = true;
        buf.resize(audio.samples_interleaved(), 0.0);
        audio.copy_to_slice_interleaved(&mut buf);
        let mono = buf.chunks_exact(channels).map(|c| {
            let v = c.iter().sum::<f32>() / channels as f32;
            if v.is_finite() { v.clamp(-1.0, 1.0) } else { 0.0 }
        });
        if rate == timeline.rate {
            timeline.mono.extend(mono);
            timeline.advance(audio.frames() as u64)?;
        } else {
            // A later stream at another rate is brought to the first one (nearest sample).
            let mono: Vec<f32> = mono.collect();
            let ticks = mono.len() as u64 * timeline.rate + timeline.carry;
            let n = ticks / rate;
            timeline.carry = ticks % rate;
            timeline
                .mono
                .extend((0..n).map(|i| mono[(i * mono.len() as u64 / n) as usize]));
            timeline.advance(n)?;
        }
    }
    if !decoded {
        bail!("no decodable audio");
    }
    timeline.finish();

    Ok(Spectrum {
        bands,
        fps,
        frames: to_levels(&timeline.db),
        duration_ms: (timeline.total * 1000 / timeline.rate) as u32,
    })
}

/// The mono samples of the track, analysed frame by frame as they arrive.
struct Timeline {
    analyzer: Analyzer,
    fps: u64,
    rate: u64,
    /// Samples so far; only those not yet analysed are held, `mono[0]` is number `base`.
    total: u64,
    base: u64,
    mono: Vec<f32>,
    frame: u64,
    /// Remainder of the rate conversion.
    carry: u64,
    db: Vec<f32>,
}

impl Timeline {
    fn new(bands: u8, fps: u8, rate: u32) -> Self {
        Timeline {
            analyzer: Analyzer::new(bands),
            fps: fps.into(),
            rate: rate.into(),
            total: 0,
            base: 0,
            mono: Vec::new(),
            frame: 0,
            carry: 0,
            db: Vec::new(),
        }
    }

    /// Frame k starts at sample k * rate / fps.
    fn start(&self, frame: u64) -> u64 {
        frame * self.rate / self.fps
    }

    /// Refuses `added` more samples beyond the limit.
    fn check(&self, added: u64) -> Result<()> {
        if self.total.saturating_add(added) > MAX_SECS * self.rate {
            bail!("longer than 30 minutes");
        }
        Ok(())
    }

    /// Checked before anything is allocated: `samples` comes from the file.
    fn silence(&mut self, mut samples: u64) -> Result<()> {
        self.check(samples)?;
        while samples > 0 {
            let n = samples.min(WINDOW as u64);
            self.mono.resize(self.mono.len() + n as usize, 0.0);
            self.advance(n)?;
            samples -= n;
        }
        Ok(())
    }

    /// Counts the `added` samples just appended and analyses the frames now complete.
    fn advance(&mut self, added: u64) -> Result<()> {
        self.check(added)?;
        self.total += added;
        loop {
            let start = self.start(self.frame);
            let next = self.start(self.frame + 1);
            if next.max(start + WINDOW as u64) > self.base + self.mono.len() as u64 {
                let done = (start - self.base).min(self.mono.len() as u64);
                self.mono.drain(..done as usize);
                self.base += done;
                return Ok(());
            }
            self.push_frame();
        }
    }

    /// Peak of each band over windows covering the time up to the next frame.
    fn push_frame(&mut self) {
        let start = self.start(self.frame);
        let next = self.start(self.frame + 1);
        let row = self.db.len();
        self.db.resize(row + self.analyzer.bands, f32::NEG_INFINITY);
        let last = next.saturating_sub(WINDOW as u64).max(start);
        let mut at = start;
        loop {
            let from = at.min(last);
            let samples = self.mono.get((from - self.base) as usize..).unwrap_or(&[]);
            self.analyzer.peak(samples, self.rate, &mut self.db[row..]);
            at += WINDOW as u64;
            if from + WINDOW as u64 >= next {
                break;
            }
        }
        self.frame += 1;
    }

    /// The last frames reach past the end: their windows are padded with silence.
    fn finish(&mut self) {
        while self.start(self.frame) < self.total {
            self.push_frame();
        }
    }
}

/// 0..=255 with the 95th percentile of the whole track as the ceiling.
fn to_levels(db: &[f32]) -> Vec<u8> {
    let mut sorted = db.to_vec();
    let at = (sorted.len() - 1) * 95 / 100;
    let ceil = sorted.select_nth_unstable_by(at, f32::total_cmp).1.max(MIN_CEIL_DB);
    db.iter()
        .map(|&v| ((v - ceil + RANGE_DB) / RANGE_DB * 255.0).clamp(0.0, 255.0).round() as u8)
        .collect()
}

struct Analyzer {
    bands: usize,
    hann: Vec<f32>,
    twiddles: Vec<(f32, f32)>,
    re: Vec<f32>,
    im: Vec<f32>,
}

impl Analyzer {
    fn new(bands: u8) -> Self {
        let turn = |i: usize| std::f32::consts::TAU * i as f32 / WINDOW as f32;
        Analyzer {
            bands: bands.into(),
            hann: (0..WINDOW).map(|i| 0.5 - 0.5 * turn(i).cos()).collect(),
            twiddles: (0..WINDOW / 2).map(|i| (turn(i).cos(), -turn(i).sin())).collect(),
            re: vec![0.0; WINDOW],
            im: vec![0.0; WINDOW],
        }
    }

    /// Raises each of `out` to the level in dBFS of its band in the first window of `samples`.
    fn peak(&mut self, samples: &[f32], rate: u64, out: &mut [f32]) {
        for i in 0..WINDOW {
            self.re[i] = samples.get(i).map_or(0.0, |s| s * self.hann[i]);
            self.im[i] = 0.0;
        }
        fft(&mut self.re, &mut self.im, &self.twiddles);
        let bin_hz = rate as f32 / WINDOW as f32;
        let edge = |i: usize| {
            let hz = LOW_HZ * (HIGH_HZ / LOW_HZ).powf(i as f32 / self.bands as f32);
            (hz / bin_hz).round() as usize
        };
        for (b, out) in out.iter_mut().enumerate() {
            // Narrow low bands still read one bin; bands above Nyquist read none.
            let lo = edge(b).max(1);
            let hi = edge(b + 1).max(lo + 1).min(WINDOW / 2);
            let peak = (lo..hi)
                .map(|k| self.re[k] * self.re[k] + self.im[k] * self.im[k])
                .fold(0.0f32, f32::max);
            // A full-scale sine peaks at WINDOW / 4 under a Hann window.
            let full = (WINDOW / 4) as f32;
            *out = out.max(10.0 * (peak / (full * full) + 1e-12).log10());
        }
    }
}

/// In-place radix-2 FFT; the length is a power of two, `twiddles` has half of it.
fn fft(re: &mut [f32], im: &mut [f32], twiddles: &[(f32, f32)]) {
    let n = re.len();
    let shift = usize::BITS - n.trailing_zeros();
    for i in 0..n {
        let j = i.reverse_bits() >> shift;
        if j > i {
            re.swap(i, j);
            im.swap(i, j);
        }
    }
    let mut len = 2;
    while len <= n {
        for start in (0..n).step_by(len) {
            for k in 0..len / 2 {
                let (wr, wi) = twiddles[k * (n / len)];
                let (a, b) = (start + k, start + k + len / 2);
                let tr = re[b] * wr - im[b] * wi;
                let ti = re[b] * wi + im[b] * wr;
                re[b] = re[a] - tr;
                im[b] = im[a] - ti;
                re[a] += tr;
                im[a] += ti;
            }
        }
        len *= 2;
    }
}

/// A file that starts `off` bytes in: symphonia's probe gives up on a huge ID3v2 tag
/// (big cover), so the tag is hidden from it.
struct FromOffset {
    file: File,
    off: u64,
}

impl std::io::Read for FromOffset {
    fn read(&mut self, buf: &mut [u8]) -> std::io::Result<usize> {
        self.file.read(buf)
    }
}

impl std::io::Seek for FromOffset {
    fn seek(&mut self, pos: std::io::SeekFrom) -> std::io::Result<u64> {
        use std::io::SeekFrom::*;
        let abs = self.file.seek(match pos {
            Start(p) => Start(p + self.off),
            other => other,
        })?;
        Ok(abs.saturating_sub(self.off))
    }
}

impl symphonia::core::io::MediaSource for FromOffset {
    fn is_seekable(&self) -> bool {
        true
    }
    fn byte_len(&self) -> Option<u64> {
        self.file.metadata().ok().map(|m| m.len().saturating_sub(self.off))
    }
}

/// Tags skipped one after the other before giving up.
const MAX_ID3_TAGS: usize = 8;

/// Bytes taken by the leading ID3v2 tags (0 when there is none).
fn id3v2_len(file: &mut File) -> Result<u64> {
    use std::io::{Read, Seek, SeekFrom};
    let mut off = 0;
    for _ in 0..MAX_ID3_TAGS {
        file.seek(SeekFrom::Start(off))?;
        let mut h = [0u8; 10];
        if file.read_exact(&mut h).is_err() || &h[..3] != b"ID3" {
            break;
        }
        let size = h[6..].iter().fold(0u64, |a, &b| a << 7 | u64::from(b & 0x7f));
        off += 10 + size + if h[5] & 0x10 != 0 { 10 } else { 0 };
    }
    file.seek(SeekFrom::Start(off))?;
    Ok(off)
}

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
        .context("no audio parameters")?;
    let mut decoder = symphonia::default::get_codecs()
        .make_audio_decoder(params, &AudioDecoderOptions::default())
        .context("unsupported audio codec (Opus/WebM are not supported)")?;
    let track_id = track.id;

    // Only the samples not yet analysed are held: `mono[0]` is sample number `base`.
    let mut mono: Vec<f32> = Vec::new();
    let mut buf: Vec<f32> = Vec::new();
    let (mut rate, mut total, mut base, mut frame) = (0u64, 0u64, 0u64, 0u64);
    let mut analyzer = Analyzer::new(bands);
    let mut db: Vec<f32> = Vec::new();

    loop {
        let packet = match format.next_packet() {
            Ok(Some(p)) => p,
            Ok(None) => break,
            Err(SymError::IoError(e)) if e.kind() == std::io::ErrorKind::UnexpectedEof => break,
            Err(e) => bail!("read error: {e}"),
        };
        if packet.track_id != track_id {
            continue;
        }
        let audio = match decoder.decode(&packet) {
            Ok(a) => a,
            Err(SymError::DecodeError(_)) => continue, // corrupt frame: skip it
            Err(e) => bail!("decode error: {e}"),
        };
        let channels = audio.spec().channels().count();
        if rate == 0 {
            rate = u64::from(audio.spec().rate());
        }
        if rate == 0 || channels == 0 {
            continue;
        }
        total += audio.frames() as u64;
        if total > MAX_SECS * rate {
            bail!("longer than 30 minutes");
        }
        buf.resize(audio.samples_interleaved(), 0.0);
        audio.copy_to_slice_interleaved(&mut buf);
        mono.extend(buf.chunks_exact(channels).map(|c| {
            let v = c.iter().sum::<f32>() / channels as f32;
            if v.is_finite() { v.clamp(-1.0, 1.0) } else { 0.0 }
        }));

        // Frame k starts at sample k * rate / fps.
        let mut start = frame * rate / u64::from(fps);
        while start + WINDOW as u64 <= base + mono.len() as u64 {
            analyzer.push(&mono[(start - base) as usize..][..WINDOW], rate, &mut db);
            frame += 1;
            start = frame * rate / u64::from(fps);
        }
        let done = (start - base).min(mono.len() as u64);
        mono.drain(..done as usize);
        base += done;
    }
    if total == 0 {
        bail!("no decodable audio");
    }
    // The last frames reach past the end: the window is padded with silence.
    loop {
        let start = frame * rate / u64::from(fps);
        if start >= total {
            break;
        }
        let tail = mono.get((start - base) as usize..).unwrap_or(&[]);
        analyzer.push(tail, rate, &mut db);
        frame += 1;
    }

    Ok(Spectrum {
        bands,
        fps,
        frames: to_levels(&db),
        duration_ms: (total * 1000 / rate) as u32,
    })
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

    /// Appends the level in dBFS of each band for `samples` (at most one window).
    fn push(&mut self, samples: &[f32], rate: u64, out: &mut Vec<f32>) {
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
        for b in 0..self.bands {
            // Narrow low bands still read one bin; bands above Nyquist read none.
            let lo = edge(b).max(1);
            let hi = edge(b + 1).max(lo + 1).min(WINDOW / 2);
            let peak = (lo..hi)
                .map(|k| self.re[k] * self.re[k] + self.im[k] * self.im[k])
                .fold(0.0f32, f32::max);
            // A full-scale sine peaks at WINDOW / 4 under a Hann window.
            let full = (WINDOW / 4) as f32;
            out.push(10.0 * (peak / (full * full) + 1e-12).log10());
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

/// Bytes taken by a leading ID3v2 tag (0 when there is none).
fn id3v2_len(file: &mut File) -> Result<u64> {
    use std::io::{Read, Seek, SeekFrom};
    let mut h = [0u8; 10];
    let n = if file.read_exact(&mut h).is_ok() && &h[..3] == b"ID3" {
        let size = h[6..].iter().fold(0u64, |a, &b| a << 7 | u64::from(b & 0x7f));
        10 + size + if h[5] & 0x10 != 0 { 10 } else { 0 }
    } else {
        0
    };
    file.seek(SeekFrom::Start(n))?;
    Ok(n)
}

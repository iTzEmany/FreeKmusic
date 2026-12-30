//! Tempo, intensity and lyrics language of a track.
use crate::api::spectrum::{decode, fft, tables, Block};
use anyhow::{anyhow, Result};
use whatlang::{Detector, Lang};

/// Seconds analysed, from the middle of the track.
const SECS: u64 = 120;

pub struct Measure {
    /// None when there is no usable pulse, e.g. a silent or very short file.
    pub bpm: Option<f64>,
    /// 0..=100.
    pub intensity: f64,
}

/// Tempo and intensity of the middle 120 s, on a low priority thread. The file is only read.
/// Opus/WebM and unreadable files return an error.
pub fn measure(path: String) -> Result<Measure> {
    std::thread::Builder::new()
        .spawn(move || {
            lower_priority();
            analyse(&path)
        })?
        .join()
        .map_err(|_| anyhow!("the measure failed on this file"))?
}

/// Only for a thread of our own: without privileges the priority cannot be raised back.
fn lower_priority() {
    #[cfg(any(target_os = "linux", target_os = "android"))]
    {
        extern "C" {
            fn setpriority(which: i32, who: u32, priority: i32) -> i32;
        }
        // PRIO_PROCESS with id 0 is the calling thread on Linux.
        unsafe { setpriority(0, 0, 10) };
    }
    #[cfg(windows)]
    {
        extern "system" {
            fn GetCurrentThread() -> *mut std::ffi::c_void;
            fn SetThreadPriority(thread: *mut std::ffi::c_void, priority: i32) -> i32;
        }
        // THREAD_PRIORITY_BELOW_NORMAL
        unsafe { SetThreadPriority(GetCurrentThread(), -1) };
    }
}

fn analyse(path: &str) -> Result<Measure> {
    let mut meter = Meter::new();
    let seeked = decode(path, Some(SECS), &mut |rate, block| Ok(meter.push(rate, block)));
    // A refused seek, or a guessed length that led past the end: read from the start.
    if seeked.is_err() || meter.len < meter.rate * 30 {
        let mut full = Meter::new();
        decode(path, None, &mut |rate, block| Ok(full.push(rate, block)))?;
        if full.len > meter.len {
            meter = full;
        }
    }
    Ok(meter.finish())
}

/// Overlapping Hann windows over a stream, as FFT magnitudes.
struct Frames {
    hop: usize,
    hann: Vec<f32>,
    twiddles: Vec<(f32, f32)>,
    held: Vec<f32>,
    re: Vec<f32>,
    im: Vec<f32>,
}

impl Frames {
    fn new(n: usize) -> Self {
        let (hann, twiddles) = tables(n);
        Frames { hop: n / 2, hann, twiddles, held: Vec::new(), re: vec![0.0; n], im: vec![0.0; n] }
    }

    /// Calls `frame` with the first half of the spectrum of each window now complete.
    fn push(&mut self, samples: &[f32], mut frame: impl FnMut(&[f32])) {
        let n = self.hann.len();
        self.held.extend_from_slice(samples);
        let mut at = 0;
        let mut mags = vec![0.0; n / 2];
        while at + n <= self.held.len() {
            for i in 0..n {
                self.re[i] = self.held[at + i] * self.hann[i];
                self.im[i] = 0.0;
            }
            fft(&mut self.re, &mut self.im, &self.twiddles);
            for (k, m) in mags.iter_mut().enumerate() {
                *m = self.re[k].hypot(self.im[k]);
            }
            frame(&mags);
            at += self.hop;
        }
        self.held.drain(..at);
    }
}

/// The features of the prototype (docs/feature/daylist-filtri-prototipo.rs), streamed.
struct Meter {
    /// Rate after the reduction, and samples taken at that rate.
    rate: u64,
    len: u64,
    /// Samples averaged into one, to bring 88.2 kHz and above down to 44.1-48 kHz.
    step: usize,
    sum: f32,
    summed: usize,
    timbre: Frames,
    prev: Vec<f32>,
    /// Sums of the rising flux, the magnitudes, and magnitude times frequency.
    rising: f64,
    total: f64,
    weighted: f64,
    onset: Frames,
    onset_prev: Vec<f32>,
    envelope: Vec<f32>,
}

impl Meter {
    fn new() -> Self {
        Meter {
            rate: 0,
            len: 0,
            step: 1,
            sum: 0.0,
            summed: 0,
            timbre: Frames::new(2048),
            prev: vec![0.0; 1024],
            rising: 0.0,
            total: 0.0,
            weighted: 0.0,
            onset: Frames::new(1024),
            onset_prev: vec![0.0; 512],
            envelope: Vec::new(),
        }
    }

    /// False once the 120 s are in.
    fn push(&mut self, rate: u64, block: Block) -> bool {
        self.step = (rate / 44_100).max(1) as usize;
        self.rate = rate / self.step as u64;
        let left = (SECS * self.rate).saturating_sub(self.len);
        let zeros;
        let samples = match block {
            Block::Audio(mono) => mono,
            Block::Silence(n) => {
                zeros = vec![0.0; n.min(left.saturating_mul(self.step as u64)) as usize];
                &zeros[..]
            }
        };
        let mut reduced = Vec::with_capacity(samples.len() / self.step + 1);
        for &s in samples {
            self.sum += s;
            self.summed += 1;
            if self.summed >= self.step {
                reduced.push(self.sum / self.summed as f32);
                (self.sum, self.summed) = (0.0, 0);
            }
        }
        reduced.truncate(left as usize);
        self.len += reduced.len() as u64;
        self.analyse(&reduced);
        self.len < SECS * self.rate
    }

    fn analyse(&mut self, samples: &[f32]) {
        let bin_hz = self.rate as f64 / 2048.0;
        self.timbre.push(samples, |mags| {
            let mut up = 0f32;
            for (k, &m) in mags.iter().enumerate().skip(1) {
                up += (m - self.prev[k]).max(0.0);
                self.weighted += f64::from(m) * k as f64 * bin_hz;
                self.total += f64::from(m);
                self.prev[k] = m;
            }
            self.rising += f64::from(up);
        });
        self.onset.push(samples, |mags| {
            let mut up = 0.0;
            for (k, &m) in mags.iter().enumerate() {
                let m = (1.0 + 10.0 * m).ln();
                up += (m - self.onset_prev[k]).max(0.0);
                self.onset_prev[k] = m;
            }
            self.envelope.push(up);
        });
    }

    fn finish(&self) -> Measure {
        let total = self.total.max(1e-9);
        let (flux, centroid) = (self.rising / total, self.weighted / total);
        let intensity = 100.0
            * (0.6 * ((centroid - 780.0) / 2740.0).clamp(0.0, 1.0)
                + 0.4 * ((flux - 0.17) / 0.14).clamp(0.0, 1.0));
        Measure { bpm: tempo(&self.envelope, self.rate as f32 / 512.0), intensity }
    }
}

/// Onset-envelope autocorrelation with a log-normal prior around 125 BPM. The prototype also
/// weighed the lag twice as long: any weight above 0 did worse, on synthetic beats and on 74 real songs.
/// `fps` is the envelope's frame rate.
fn tempo(envelope: &[f32], fps: f32) -> Option<f64> {
    let half = ((fps / 2.0) as usize).max(1);
    let o: Vec<f32> = (0..envelope.len())
        .map(|i| {
            let near = &envelope[i.saturating_sub(half)..(i + half).min(envelope.len())];
            (envelope[i] - near.iter().sum::<f32>() / near.len() as f32).max(0.0)
        })
        .collect();
    // Lags of 220 and 50 BPM.
    let (short, long) = ((fps * 60.0 / 220.0) as usize, (fps * 60.0 / 50.0) as usize);
    let max = long + 2;
    if short < 2 || o.len() < max * 2 {
        return None;
    }
    let ac: Vec<f32> = (0..max)
        .map(|l| o.iter().zip(&o[l..]).map(|(a, b)| a * b).sum::<f32>() / (o.len() - l) as f32)
        .collect();
    if ac[0] <= 1e-9 {
        return None;
    }
    let score = |l: usize| {
        let p = (fps * 60.0 / l as f32 / 125.0).log2();
        ac[l] * (-0.5 * (p / 0.6).powi(2)).exp()
    };
    // Only a peak of the autocorrelation is a period; the parabola stays within half a lag.
    let l = (short..=long)
        .filter(|&l| ac[l] > 0.0 && ac[l] >= ac[l - 1] && ac[l] > ac[l + 1])
        .max_by(|&a, &b| score(a).total_cmp(&score(b)))?;
    let (a, m, c) = (ac[l - 1], ac[l], ac[l + 1]);
    let d = 0.5 * (a - c) / (a - 2.0 * m + c);
    // The shortest lags round to a little over 220 BPM at low rates.
    Some(f64::from(60.0 * fps / (l as f32 + d))).filter(|b| (45.0..=232.0).contains(b))
}

pub struct Languages {
    /// ISO 639-1 codes.
    pub main: Option<String>,
    pub second: Option<String>,
}

const LANGS: [(Lang, &str); 12] = [
    (Lang::Eng, "en"),
    (Lang::Ita, "it"),
    (Lang::Spa, "es"),
    (Lang::Fra, "fr"),
    (Lang::Deu, "de"),
    (Lang::Por, "pt"),
    (Lang::Jpn, "ja"),
    (Lang::Kor, "ko"),
    (Lang::Cmn, "zh"),
    (Lang::Rus, "ru"),
    (Lang::Ara, "ar"),
    (Lang::Hin, "hi"),
];
/// Share of the characters a second language must cover.
const SECOND_SHARE: f64 = 0.3;

/// Languages of a lyrics text without timestamps.
pub fn languages(text: String) -> Languages {
    let detector = Detector::with_allowlist(LANGS.iter().map(|(l, _)| *l).collect());
    let sure = |text: &str| {
        let info = detector.detect(text).filter(|i| i.confidence() >= 0.5)?;
        LANGS.iter().find(|(l, _)| *l == info.lang()).map(|(_, code)| *code)
    };
    let lines: Vec<&str> = text.lines().map(str::trim).filter(|l| !l.is_empty()).collect();
    let all = lines.join("\n");
    let mut main = sure(&all);
    let chars = all.chars().count().max(1) as f64;
    // The best share of the text that the windows of one size give to each language.
    let mut shares = std::collections::BTreeMap::new();
    for size in [4, 8] {
        let mut covered = std::collections::BTreeMap::new();
        for window in lines.chunks(size) {
            let window = window.join("\n");
            if let Some(code) = sure(&window) {
                *covered.entry(code).or_insert(0) += window.chars().count();
            }
        }
        for (code, n) in covered {
            let share = shares.entry(code).or_insert(0.0);
            *share = f64::max(*share, n as f64 / chars);
        }
    }
    let widest = |not: Option<&str>| {
        shares
            .iter()
            .filter(|&(&code, &share)| Some(code) != not && share >= SECOND_SHARE)
            .max_by(|a, b| a.1.total_cmp(b.1))
            .map(|(&code, _)| code)
    };
    // A text in two languages can leave the whole unsure: its windows decide.
    if main.is_none() {
        main = widest(None);
    }
    let second = main.and_then(|m| widest(Some(m)));
    Languages { main: main.map(String::from), second: second.map(String::from) }
}

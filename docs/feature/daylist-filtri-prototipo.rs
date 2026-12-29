//! Prototype of the kickoff spike (2026-12-29), kept as a reference for phase 281: not compiled by the project.
//! Proof and numbers in feature-daylist-filtri.md, "Prova tecnica". Ship with prior centre 125 BPM, sigma 0.6 (here 115 / 0.9).
//! Input: mono samples of the 120 s in the middle of the track.
mod decode;
mod off;
use std::time::Instant;
use rustfft::{num_complex::Complex, FftPlanner};

/// (flux, onsets/s, centroid Hz, zcr): all independent of the overall gain.
fn features(x: &[f32], rate: u32) -> (f32, f32, f32, f32) {
    const N: usize = 2048;
    const H: usize = 1024;
    let fft = FftPlanner::<f32>::new().plan_fft_forward(N);
    let hann: Vec<f32> = (0..N).map(|i| 0.5 - 0.5 * (std::f32::consts::TAU * i as f32 / N as f32).cos()).collect();
    let mut prev = vec![0.0f32; N / 2];
    let (mut num, mut den, mut cn, mut cd) = (0f64, 0f64, 0f64, 0f64);
    let mut flux = Vec::new();
    let mut at = 0;
    while at + N <= x.len() {
        let mut b: Vec<Complex<f32>> = (0..N).map(|i| Complex::new(x[at + i] * hann[i], 0.0)).collect();
        fft.process(&mut b);
        let (mut up, mut sum) = (0f32, 0f32);
        for k in 1..N / 2 {
            let m = b[k].norm();
            up += (m - prev[k]).max(0.0);
            sum += m;
            cn += m as f64 * k as f64 * rate as f64 / N as f64;
            cd += m as f64;
            prev[k] = m;
        }
        num += up as f64;
        den += sum as f64;
        flux.push(if sum > 1e-3 { up / sum } else { 0.0 });
        at += H;
    }
    // onset = local flux maximum clearly above the +-0.5 s mean
    let w = (rate as usize / H / 2).max(1);
    let mut n = 0;
    let mut last = 0;
    for i in 1..flux.len().saturating_sub(1) {
        let r = &flux[i.saturating_sub(w)..(i + w).min(flux.len())];
        let mean = r.iter().sum::<f32>() / r.len() as f32;
        if flux[i] > flux[i - 1] && flux[i] >= flux[i + 1] && flux[i] > mean * 1.25 + 0.02 && i - last >= 3 { n += 1; last = i; }
    }
    let secs = x.len() as f32 / rate as f32;
    let zc = x.windows(2).filter(|p| (p[0] >= 0.0) != (p[1] >= 0.0)).count();
    ((num / den.max(1e-9)) as f32, n as f32 / secs, (cn / cd.max(1e-9)) as f32, zc as f32 / secs)
}

/// Onset-envelope autocorrelation with a log-normal prior around 115 BPM. (bpm, peak strength)
fn own_tempo(x: &[f32], rate: u32, double: f32) -> (f32, f32) {
    const N: usize = 1024;
    const H: usize = 512;
    let fft = FftPlanner::<f32>::new().plan_fft_forward(N);
    let mut prev = vec![0.0f32; N / 2];
    let mut b = vec![Complex::new(0.0f32, 0.0); N];
    let mut env = Vec::new();
    for w in x.windows(N).step_by(H) {
        for (i, v) in w.iter().enumerate() { b[i] = Complex::new(v * (0.5 - 0.5 * (std::f32::consts::TAU * i as f32 / N as f32).cos()), 0.0); }
        fft.process(&mut b);
        let mut up = 0.0;
        for k in 0..N / 2 { let m = (1.0 + 10.0 * b[k].norm()).ln(); up += (m - prev[k]).max(0.0); prev[k] = m; }
        env.push(up);
    }
    let w = (rate as usize / H / 2).max(1);
    let o: Vec<f32> = (0..env.len()).map(|i| { let r = &env[i.saturating_sub(w)..(i + w).min(env.len())]; (env[i] - r.iter().sum::<f32>() / r.len() as f32).max(0.0) }).collect();
    let fps = rate as f32 / H as f32;
    let max = (fps * 60.0 / 50.0) as usize * 2 + 2;
    if o.len() < max * 2 { return (0.0, 0.0); }
    let ac: Vec<f32> = (0..max).map(|l| o.iter().zip(&o[l..]).map(|(a, b)| a * b).sum::<f32>() / (o.len() - l) as f32).collect();
    let score = |l: usize| {
        let p = (fps * 60.0 / l as f32 / 115.0).log2();
        (ac[l] + double * ac[2 * l]) * (-0.5 * (p / 0.9).powi(2)).exp()
    };
    let l = ((fps * 60.0 / 220.0) as usize..=(fps * 60.0 / 50.0) as usize).max_by(|&a, &b| score(a).total_cmp(&score(b))).unwrap();
    let l = (l - 1..=l + 1).max_by(|&a, &b| ac[a].total_cmp(&ac[b])).unwrap();
    let (a, m, c) = (ac[l - 1], ac[l], ac[l + 1]);
    let d = if a - 2.0 * m + c < 0.0 { 0.5 * (a - c) / (a - 2.0 * m + c) } else { 0.0 };
    (60.0 * fps / (l as f32 + d), m / ac[0].max(1e-9))
}

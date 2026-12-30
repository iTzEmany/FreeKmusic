use metadata_god::api::traits::{languages, measure, Measure};

/// A fresh temp dir per test, removed when it goes out of scope.
struct Dir(std::path::PathBuf);

impl Dir {
    fn new(test: &str) -> Dir {
        let dir = std::path::Path::new(env!("CARGO_TARGET_TMPDIR"))
            .join(format!("traits-{}-{test}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        Dir(dir)
    }

    fn file(&self, name: &str) -> String {
        self.0.join(name).to_str().unwrap().to_string()
    }
}

impl Drop for Dir {
    fn drop(&mut self) {
        let _ = std::fs::remove_dir_all(&self.0);
    }
}

fn ffmpeg(args: &[&str]) {
    let status = std::process::Command::new("ffmpeg").args(["-v", "error", "-y"]).args(args).status().unwrap();
    assert!(status.success(), "ffmpeg {args:?}");
}

/// A kick on each beat and a quieter noise hat between the beats.
fn drums(out: &str, bpm: u32, secs: u32, rate: u32, extra: &[&str]) {
    let beat = 60.0 / f64::from(bpm);
    let source = format!(
        "aevalsrc=0.8*sin(2*PI*60*t)*exp(-30*mod(t\\,{beat}))\
         +0.2*(random(0)*2-1)*exp(-80*mod(t+{half}\\,{beat})):s={rate}:d={secs}",
        half = beat / 2.0
    );
    let mut args = vec!["-f", "lavfi", "-i", &source];
    args.extend_from_slice(extra);
    args.push(out);
    ffmpeg(&args);
}

/// Clicks of a 2 kHz tone on each beat.
fn clicks(out: &str, bpm: u32, secs: u32) {
    let beat = 60.0 / f64::from(bpm);
    let source = format!("aevalsrc=0.8*sin(2*PI*2000*t)*lt(mod(t\\,{beat})\\,0.02):s=44100:d={secs}");
    ffmpeg(&["-f", "lavfi", "-i", &source, out]);
}

fn assert_bpm(m: &Measure, bpm: u32, what: &str) {
    let got = m.bpm.expect(what);
    println!("{what}: {bpm} -> {got:.2} BPM, intensity {:.1}", m.intensity);
    assert!((got / f64::from(bpm) - 1.0).abs() <= 0.04, "{what}: {bpm} -> {got}");
}

#[test]
fn tempo_of_drum_and_click_files() {
    let dir = Dir::new("tempo");
    for bpm in [100, 125, 150] {
        let p = dir.file(&format!("d{bpm}.wav"));
        drums(&p, bpm, 40, 44_100, &[]);
        assert_bpm(&measure(p).unwrap(), bpm, "drums 40 s");
        let p = dir.file(&format!("c{bpm}.wav"));
        clicks(&p, bpm, 40);
        assert_bpm(&measure(p).unwrap(), bpm, "clicks 40 s");
    }
}

struct Rng(u64);

impl Rng {
    fn next(&mut self) -> u64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        self.0
    }

    fn f(&mut self) -> f32 {
        (self.next() % 1_000_000) as f32 / 1_000_000.0
    }
}

/// Noise swelling with a slow attack, around and beyond the tempo bounds, with jitter.
fn swells(out: &str, seed: u64, rate: u32) {
    let mut r = Rng(seed | 1);
    for _ in 0..8 {
        r.next();
    }
    let secs = 30 + (r.next() % 10) as usize;
    let period = if r.next() % 2 == 0 { 0.2 + r.f() * 0.15 } else { 1.1 + r.f() * 0.7 };
    let attack = 0.05 + r.f() * 0.9;
    let power = 1.0 + r.f() * 4.0;
    let jitter = r.f() * 0.2;
    let floor = r.f() * 0.1;
    let (mut start, mut len) = (0.0f32, period);
    let mut data = Vec::new();
    for i in 0..secs * rate as usize {
        let t = i as f32 / rate as f32;
        if t - start >= len {
            start += len;
            len = period * (1.0 + jitter * (r.f() - 0.5));
        }
        let ph = (t - start) / len;
        let e = if ph < attack { (ph / attack).powf(power) } else { 1.0 - (ph - attack) / (1.0 - attack) };
        let x = (r.f() * 2.0 - 1.0) * (floor + e.max(0.0) * 0.8);
        data.extend(((x.clamp(-1.0, 1.0) * 30000.0) as i16).to_le_bytes());
    }
    let mut wav = b"RIFF".to_vec();
    wav.extend((data.len() as u32 + 36).to_le_bytes());
    wav.extend(b"WAVEfmt ");
    wav.extend([16, 0, 0, 0, 1, 0, 1, 0]);
    wav.extend(rate.to_le_bytes());
    wav.extend((rate * 2).to_le_bytes());
    wav.extend([2, 0, 16, 0]);
    wav.extend(b"data");
    wav.extend((data.len() as u32).to_le_bytes());
    wav.extend(data);
    std::fs::write(out, wav).unwrap();
}

fn in_range(bpm: Option<f64>) -> bool {
    bpm.is_none_or(|b| (45.0..=232.0).contains(&b))
}

#[test]
fn tempo_is_in_range_or_none() {
    let dir = Dir::new("swell");
    let p = dir.file("swell.wav");
    for (seed, rate) in [(100_124, 8000), (100_420, 8000), (100_947, 44_100), (101_165, 8000)] {
        swells(&p, seed, rate);
        let bpm = measure(p.clone()).unwrap().bpm;
        assert!(in_range(bpm), "seed {seed}: {bpm:?}");
    }
}

#[test]
fn slow_and_fast_clicks_give_the_tempo_or_its_octave() {
    let dir = Dir::new("bounds");
    for bpm in [65u32, 175] {
        let p = dir.file(&format!("c{bpm}.wav"));
        clicks(&p, bpm, 40);
        let got = measure(p).unwrap().bpm.expect("a tempo");
        assert!(in_range(Some(got)), "{bpm} -> {got}");
        assert!([0.5, 1.0, 2.0].iter().any(|o| (got / (f64::from(bpm) * o) - 1.0).abs() <= 0.04), "{bpm} -> {got}");
    }
}

/// A WAV of `secs` of beats then `silent` seconds of nothing, whose header claims `declared` seconds.
fn overstated(out: &str, secs: u32, silent: u32, declared: u32) {
    let source = format!("aevalsrc=0.8*sin(2*PI*2000*t)*lt(mod(t\\,0.48)\\,0.02)*lt(t\\,{secs}):s=8000:d={}", secs + silent);
    ffmpeg(&["-f", "lavfi", "-i", &source, "-bitexact", out]);
    let mut bytes = std::fs::read(out).unwrap();
    assert_eq!(&bytes[36..40], b"data");
    let len = declared * 16_000;
    bytes[4..8].copy_from_slice(&(len + 36).to_le_bytes());
    bytes[40..44].copy_from_slice(&len.to_le_bytes());
    std::fs::write(out, bytes).unwrap();
}

/// The middle of the declared length is near the end of the file, or past it.
#[test]
fn a_header_that_overstates_the_length_is_read_from_the_start() {
    let dir = Dir::new("overstated");
    let p = dir.file("a.wav");
    // Entered at 90 s of 100: only the silence is left.
    overstated(&p, 80, 20, 300);
    assert_bpm(&measure(p.clone()).unwrap(), 125, "short read");
    // Entered at 440 s of 40: the seek is refused.
    overstated(&p, 40, 0, 1000);
    assert_bpm(&measure(p).unwrap(), 125, "refused seek");
}

#[test]
fn long_files_in_every_format_are_measured_in_the_middle() {
    let dir = Dir::new("formats");
    for ext in ["mp3", "m4a", "flac", "ogg", "wav"] {
        let p = dir.file(&format!("d.{ext}"));
        let extra: &[&str] = if ext == "ogg" { &["-c:a", "libvorbis"] } else { &[] };
        drums(&p, 125, 200, 44_100, extra);
        assert_bpm(&measure(p).unwrap(), 125, ext);
    }
}

/// Silent outside the middle 120 s: only a seek to the middle hears the whole beat.
#[test]
fn only_the_middle_is_analysed() {
    let dir = Dir::new("middle");
    let p = dir.file("d.flac");
    ffmpeg(&["-f", "lavfi", "-i",
        "aevalsrc=0.8*sin(2*PI*if(between(t\\,100\\,220)\\,100\\,6000)*t)*exp(-30*mod(t\\,0.5)):s=22050:d=320",
        &p]);
    let m = measure(p).unwrap();
    // 100 Hz hits only (flux alone, 40 at most): nothing of the 6 kHz around them.
    assert!(m.intensity <= 40.5, "{}", m.intensity);
}

#[test]
fn half_volume_keeps_the_intensity() {
    let dir = Dir::new("volume");
    let (loud, soft) = (dir.file("loud.wav"), dir.file("soft.wav"));
    clicks(&loud, 125, 30);
    ffmpeg(&["-i", &loud, "-af", "volume=0.5", &soft]);
    let (a, b) = (measure(loud).unwrap(), measure(soft).unwrap());
    println!("intensity {:.2} / half volume {:.2}", a.intensity, b.intensity);
    assert!(a.intensity > 5.0 && a.intensity < 95.0 && (a.intensity - b.intensity).abs() <= 2.0);
}

#[test]
fn a_96khz_file_measures_like_48khz() {
    let dir = Dir::new("rate");
    let (low, high) = (dir.file("48.wav"), dir.file("96.wav"));
    clicks(&low, 125, 30);
    ffmpeg(&["-i", &low, "-ar", "48000", &dir.file("in.wav")]);
    ffmpeg(&["-i", &dir.file("in.wav"), "-ar", "96000", &high]);
    let low = dir.file("in.wav");
    let (a, b) = (measure(low).unwrap(), measure(high).unwrap());
    println!("48k {:?} {:.2} / 96k {:?} {:.2}", a.bpm, a.intensity, b.bpm, b.intensity);
    assert!((a.intensity - b.intensity).abs() <= 2.0);
    assert!((a.bpm.unwrap() / b.bpm.unwrap() - 1.0).abs() <= 0.01);
}

#[test]
fn silent_and_very_short_files_have_no_tempo() {
    let dir = Dir::new("silent");
    for (name, secs) in [("silent.wav", "40"), ("short.wav", "1"), ("tiny.wav", "0.01")] {
        let p = dir.file(name);
        ffmpeg(&["-f", "lavfi", "-i", "anullsrc=r=44100:cl=mono", "-t", secs, &p]);
        let m = measure(p).unwrap();
        assert_eq!((m.bpm, m.intensity), (None, 0.0), "{name}");
    }
}

#[test]
fn unsupported_empty_and_garbage_files_are_errors() {
    let dir = Dir::new("errors");
    let opus = dir.file("tone.opus");
    ffmpeg(&["-f", "lavfi", "-i", "sine=duration=2", "-c:a", "libopus", &opus]);
    let err = measure(opus).err().expect("accepted").to_string();
    assert!(err.contains("Opus"), "{err}");
    let empty = dir.file("empty.mp3");
    std::fs::write(&empty, b"").unwrap();
    let junk = dir.file("junk.flac");
    std::fs::write(&junk, (0..8192u32).map(|i| (i.wrapping_mul(2_654_435_761) >> 13) as u8).collect::<Vec<_>>()).unwrap();
    for p in [empty, junk, "/no/such/file.mp3".to_string()] {
        assert!(measure(p.clone()).is_err(), "{p}");
    }
}

/// Errors and partial results are fine; a panic would surface as "the measure failed".
#[test]
fn truncated_files_never_panic() {
    let dir = Dir::new("cut");
    for ext in ["mp3", "m4a", "flac", "wav"] {
        let whole = dir.file(&format!("whole.{ext}"));
        drums(&whole, 125, 150, 22_050, &[]);
        let bytes = std::fs::read(whole).unwrap();
        let p = dir.file(&format!("cut.{ext}"));
        for len in [10, 1000, bytes.len() / 3, bytes.len() - 1] {
            std::fs::write(&p, &bytes[..len]).unwrap();
            match measure(p.clone()) {
                Ok(m) => assert!(in_range(m.bpm), "{ext} cut at {len}: {:?}", m.bpm),
                Err(e) => assert!(!e.to_string().contains("measure failed"), "{ext} cut at {len}"),
            }
        }
    }
}

#[test]
fn measure_does_not_touch_the_file() {
    let dir = Dir::new("readonly");
    let p = dir.file("d.mp3");
    drums(&p, 125, 30, 44_100, &[]);
    let before = (std::fs::read(&p).unwrap(), std::fs::metadata(&p).unwrap().modified().unwrap());
    measure(p.clone()).unwrap();
    let after = (std::fs::read(&p).unwrap(), std::fs::metadata(&p).unwrap().modified().unwrap());
    assert!(before == after);
}

const ITALIAN: [&str; 4] = [
    "Stamattina la città si sveglia piano",
    "e io cammino ancora senza una ragione",
    "le finestre aperte sopra il mercato",
    "mi raccontano di quando eravamo insieme",
];
const ENGLISH: [&str; 4] = [
    "The morning light is falling on the river",
    "and I keep walking with nowhere to go",
    "there is a window open above the market",
    "that tells me about the days we had together",
];

const SPANISH: [&str; 4] = [
    "La luz de la mañana cae sobre el río",
    "y sigo caminando sin tener a dónde ir",
    "hay una ventana abierta sobre el mercado",
    "que me cuenta los días que vivimos juntos",
];

/// `blocks` of four lines each.
fn lyrics(blocks: &[[&str; 4]]) -> String {
    blocks.concat().join("\n")
}

fn langs(text: String) -> (Option<String>, Option<String>) {
    let l = languages(text);
    (l.main, l.second)
}

#[test]
fn all_italian_is_italian() {
    assert_eq!(langs(lyrics(&[ITALIAN; 6])), (Some("it".into()), None));
}

#[test]
fn half_italian_half_english_has_both() {
    let text = lyrics(&[ITALIAN, ITALIAN, ITALIAN, ENGLISH, ENGLISH, ENGLISH]);
    let (main, second) = langs(text);
    let mut both = [main.expect("main"), second.expect("second")];
    both.sort();
    assert_eq!(both, ["en", "it"]);
}

#[test]
fn half_spanish_half_english_has_both() {
    let text = lyrics(&[SPANISH, SPANISH, SPANISH, ENGLISH, ENGLISH, ENGLISH]);
    let (main, second) = langs(text);
    let mut both = [main.expect("main"), second.expect("second")];
    both.sort();
    assert_eq!(both, ["en", "es"]);
}

/// More than the 30 % asked, less than half.
#[test]
fn a_third_of_english_is_a_second_language() {
    let text = lyrics(&[ITALIAN, ITALIAN, ENGLISH, ITALIAN, ITALIAN, ENGLISH, ENGLISH, ITALIAN]);
    assert_eq!(langs(text), (Some("it".into()), Some("en".into())));
}

#[test]
fn a_short_english_chorus_stays_italian() {
    let mut blocks = vec![ITALIAN; 9];
    blocks.insert(4, ENGLISH);
    assert_eq!(langs(lyrics(&blocks)), (Some("it".into()), None));
}

/// Too short for windows of 4 lines to be sure of, not for one of 8.
#[test]
fn short_lines_are_read_in_windows_of_eight() {
    let short = [
        "all that we had", "you know I need you", "all that we had", "lost inside my head",
        "take me far away", "lost inside my head", "time is running out", "take me far away",
    ];
    let text = lyrics(&[ITALIAN, ITALIAN]) + "\n" + &short.join("\n");
    assert_eq!(langs(text), (Some("it".into()), Some("en".into())));
}

#[test]
fn a_guess_under_half_confidence_is_no_language() {
    assert_eq!(langs("no no no".into()), (None, None));
}

#[test]
fn empty_text_has_no_language() {
    for text in ["", "\n  \n", "123 ... !!!"] {
        assert_eq!(langs(text.to_string()), (None, None), "{text:?}");
    }
}

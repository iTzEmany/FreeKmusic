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
            if let Err(e) = measure(p.clone()) {
                assert!(!e.to_string().contains("measure failed"), "{ext} cut at {len}");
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
fn a_short_english_chorus_stays_italian() {
    let mut blocks = vec![ITALIAN; 9];
    blocks.insert(4, ENGLISH);
    assert_eq!(langs(lyrics(&blocks)), (Some("it".into()), None));
}

#[test]
fn empty_text_has_no_language() {
    for text in ["", "\n  \n", "123 ... !!!"] {
        assert_eq!(langs(text.to_string()), (None, None), "{text:?}");
    }
}

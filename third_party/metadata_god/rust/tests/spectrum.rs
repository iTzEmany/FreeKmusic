use metadata_god::api::spectrum::{spectrum, Spectrum};

fn path(name: &str) -> String {
    format!("{}/tests/fixtures/{name}", env!("CARGO_MANIFEST_DIR"))
}

/// A fresh temp dir per test, removed when it goes out of scope.
struct Dir(std::path::PathBuf);

impl Dir {
    fn new(test: &str) -> Dir {
        let dir = std::path::Path::new(env!("CARGO_TARGET_TMPDIR"))
            .join(format!("spectrum-{}-{test}", std::process::id()));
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

fn frame_count(s: &Spectrum) -> usize {
    assert_eq!(s.frames.len() % s.bands as usize, 0);
    s.frames.len() / s.bands as usize
}

#[test]
fn spectrum_fixtures_give_duration_times_fps_frames() {
    for (name, secs) in [
        ("tones.mp3", 40.07),
        ("tones2.flac", 30.0),
        ("sweep.m4a", 60.0),
        ("sweep.wav", 35.0),
        ("noise.ogg", 130.0),
    ] {
        let s = spectrum(path(name), 24, 10).unwrap();
        assert_eq!((s.bands, s.fps), (24, 10));
        assert!((s.duration_ms as f64 / 1000.0 - secs).abs() < 0.2, "{name}: {}", s.duration_ms);
        assert!((frame_count(&s) as f64 - secs * 10.0).abs() <= 2.0, "{name}: {}", frame_count(&s));
        if name.starts_with("sweep") {
            // A rising sweep: the brightest band climbs.
            let n = frame_count(&s);
            let (early, late) = (brightest(&s, n / 10), brightest(&s, n * 9 / 10));
            assert!(early + 4 < late, "{name}: {early} {late}");
        }
    }
}

fn brightest(s: &Spectrum, frame: usize) -> usize {
    let row = &s.frames[frame * s.bands as usize..][..s.bands as usize];
    (0..row.len()).max_by_key(|&b| row[b]).unwrap()
}

/// 1 kHz lies in band floor(24 * ln(1000/40) / ln(16000/40)) = 12.
#[test]
fn spectrum_a_1khz_sine_lights_its_band() {
    let dir = Dir::new("sine");
    let p = dir.file("sine.wav");
    ffmpeg(&["-f", "lavfi", "-i", "sine=frequency=1000:duration=3", "-ac", "2", &p]);
    let s = spectrum(p, 24, 10).unwrap();
    assert_eq!(frame_count(&s), 30);
    for row in s.frames.chunks(24).take(29) {
        // 1 kHz is just under the 12/13 edge (1027 Hz): the window leaks into 13,
        // and both sit above the percentile ceiling.
        assert_eq!(row[12], 255, "{row:?}");
        assert!((0..24).filter(|b| !(11..=13).contains(b)).all(|b| row[b] < 40), "{row:?}");
    }
}

#[test]
fn spectrum_silence_is_all_zero() {
    let dir = Dir::new("silence");
    let p = dir.file("silence.wav");
    ffmpeg(&["-f", "lavfi", "-i", "anullsrc=r=44100", "-t", "1", &p]);
    let s = spectrum(p, 24, 10).unwrap();
    assert!(s.frames.iter().all(|&v| v == 0));
}

#[test]
fn spectrum_limits_of_bands_and_fps() {
    for (bands, fps) in [(0, 10), (65, 10), (24, 0), (24, 31)] {
        assert!(spectrum(path("tones.mp3"), bands, fps).is_err(), "{bands} {fps}");
    }
    for (bands, fps) in [(1, 1), (64, 30)] {
        let s = spectrum(path("tones2.flac"), bands, fps).unwrap();
        assert_eq!(frame_count(&s), 30 * fps as usize);
    }
}

#[test]
fn spectrum_empty_missing_and_opus_are_errors() {
    let dir = Dir::new("errors");
    let empty = dir.file("empty.mp3");
    std::fs::write(&empty, b"").unwrap();
    let opus = dir.file("tone.opus");
    ffmpeg(&["-f", "lavfi", "-i", "sine=duration=2", "-c:a", "libopus", &opus]);
    let webm = dir.file("tone.webm");
    ffmpeg(&["-f", "lavfi", "-i", "sine=duration=2", "-c:a", "libopus", &webm]);
    for p in [empty, opus, webm, "/no/such/file.mp3".to_string()] {
        assert!(spectrum(p.clone(), 24, 10).is_err(), "{p}");
    }
}

/// Errors and partial results are fine; a panic fails the test.
#[test]
fn spectrum_truncated_and_garbage_input_never_panic() {
    let dir = Dir::new("garbage");
    for name in ["tones.mp3", "tones2.flac", "sweep.m4a", "sweep.wav", "noise.ogg"] {
        let bytes = std::fs::read(path(name)).unwrap();
        let p = dir.file(&format!("cut-{name}"));
        for len in [1, 10, 44, 100, 1000, 5000, bytes.len() / 2, bytes.len() - 1] {
            std::fs::write(&p, &bytes[..len]).unwrap();
            if let Ok(s) = spectrum(p.clone(), 24, 10) {
                assert!(frame_count(&s) <= 1400, "{name} cut at {len}");
            }
        }
        // Intact header, scrambled body.
        let mut bad = bytes.clone();
        for (i, b) in bad.iter_mut().enumerate().skip(64) {
            if i % 97 < 8 {
                *b = (i * 31) as u8;
            }
        }
        std::fs::write(&p, &bad).unwrap();
        let _ = spectrum(p, 24, 10);
    }
    for head in [&b""[..], b"ID3\x04\x00\x10\x7f\x7f\x7f\x7f", b"RIFF\xff\xff\xff\xffWAVEfmt ", b"fLaC", b"OggS"] {
        let p = dir.file("junk.bin");
        let mut bytes = head.to_vec();
        bytes.extend((0..8192u32).map(|i| (i.wrapping_mul(2_654_435_761) >> 13) as u8));
        std::fs::write(&p, bytes).unwrap();
        let _ = spectrum(p, 24, 10);
    }
}

/// The limit holds on the decoded samples, also when the header states no duration.
#[test]
fn spectrum_over_30_minutes_is_refused_even_without_a_stated_duration() {
    let dir = Dir::new("long");
    let p = dir.file("long.flac");
    // Written to a pipe, FLAC cannot go back and fill in its sample count.
    let out = std::fs::File::create(&p).unwrap();
    let status = std::process::Command::new("ffmpeg")
        .args(["-v", "error", "-f", "lavfi", "-i", "anullsrc=r=8000:cl=mono", "-t", "1801", "-f", "flac", "pipe:1"])
        .stdout(out)
        .status()
        .unwrap();
    assert!(status.success());
    let err = spectrum(p, 24, 10).err().expect("accepted");
    assert!(err.to_string().contains("30 minutes"), "{err}");
}

/// CBR or VBR MP3 of an ffmpeg lavfi source, without ID3 or Xing: it starts at a frame.
fn mp3(out: &str, source: &str, rate: &str, channels: &str, quality: &[&str]) {
    let mut args = vec!["-f", "lavfi", "-i", source, "-ar", rate, "-ac", channels, "-c:a", "libmp3lame"];
    args.extend_from_slice(quality);
    args.extend(["-write_xing", "0", "-id3v2_version", "0", out]);
    ffmpeg(&args);
}

/// The first frame where band 12 (1 kHz) is lit.
fn onset(s: &Spectrum) -> usize {
    s.frames.chunks(s.bands as usize).position(|row| row[12] >= 200).expect("no 1 kHz burst")
}

/// 60 s of 44.1 kHz mono CBR, silent but for 1 s of 1 kHz starting at 55 s.
fn burst(dir: &Dir) -> Vec<u8> {
    let p = dir.file("burst.mp3");
    mp3(&p, "aevalsrc=0.5*sin(2*PI*1000*t)*between(t\\,55\\,56):d=60", "44100", "1", &["-b:a", "128k"]);
    std::fs::read(p).unwrap()
}

#[test]
fn spectrum_places_a_late_burst_in_its_frame() {
    let dir = Dir::new("burst");
    let p = dir.file("in.mp3");
    std::fs::write(&p, burst(&dir)).unwrap();
    let s = spectrum(p, 24, 10).unwrap();
    assert!(onset(&s).abs_diff(550) <= 1, "{}", onset(&s));
}

/// Frames that fail to decode leave silence behind: what follows does not move earlier.
#[test]
fn spectrum_keeps_the_timeline_over_corrupt_frames() {
    let dir = Dir::new("corrupt");
    let mut bytes = burst(&dir);
    let (mut at, mut frame) = (0, 0);
    while at + 4 < bytes.len() {
        assert_eq!((bytes[at], bytes[at + 1], bytes[at + 2] & 0xfd), (0xff, 0xfb, 0x90), "frame {frame}");
        let len = 144 * 128_000 / 44_100 + usize::from(bytes[at + 2] >> 1 & 1);
        // 100 frames (2.6 s) with impossible side info (17 bytes in mono).
        if (400..500).contains(&frame) {
            bytes[at + 4..at + 21].fill(0xff);
        }
        at += len;
        frame += 1;
    }
    let p = dir.file("in.mp3");
    std::fs::write(&p, bytes).unwrap();
    let s = spectrum(p, 24, 10).unwrap();
    assert!(onset(&s).abs_diff(550) <= 1, "{}", onset(&s));
    assert!(frame_count(&s).abs_diff(600) <= 2, "{}", frame_count(&s));
}

/// Without a Xing tag the MP3 length is guessed from the first frames: no cut there.
#[test]
fn spectrum_reads_a_vbr_mp3_without_xing_to_the_end() {
    let dir = Dir::new("vbr");
    let p = dir.file("vbr.mp3");
    mp3(&p, "aevalsrc=(random(0)*2-1)*if(lt(t\\,10)\\,0.8\\,0.02):d=60", "44100", "1", &["-q:a", "2"]);
    let s = spectrum(p, 24, 10).unwrap();
    assert!(frame_count(&s).abs_diff(600) <= 2, "{}", frame_count(&s));
    assert!(s.frames[590 * 24..].iter().any(|&v| v > 0), "silent end");
}

/// Two streams glued together: a mono intro then stereo, and a change of sample rate.
#[test]
fn spectrum_follows_a_change_of_channels_or_rate() {
    let dir = Dir::new("change");
    let intro = dir.file("intro.mp3");
    mp3(&intro, "anullsrc=r=44100:d=5", "44100", "1", &["-b:a", "128k"]);
    for (name, rate, channels) in [("stereo", "44100", "2"), ("rate", "48000", "1")] {
        let tail = dir.file(&format!("{name}-tail.mp3"));
        mp3(&tail, "sine=frequency=1000:duration=10", rate, channels, &["-b:a", "128k"]);
        let mut bytes = std::fs::read(&intro).unwrap();
        bytes.extend(std::fs::read(&tail).unwrap());
        let p = dir.file(&format!("{name}.mp3"));
        std::fs::write(&p, bytes).unwrap();
        let s = spectrum(p, 24, 10).unwrap();
        assert!(frame_count(&s).abs_diff(150) <= 2, "{name}: {}", frame_count(&s));
        assert!(onset(&s).abs_diff(50) <= 1, "{name}: {}", onset(&s));
        assert!(s.frames[140 * 24 + 12] >= 200, "{name}: tail lost");
    }
}

/// 30 ms hits between the starts of two frames are not missed.
#[test]
fn spectrum_reads_the_whole_time_between_frames() {
    let dir = Dir::new("hop");
    let p = dir.file("hits.wav");
    ffmpeg(&["-f", "lavfi", "-i", "aevalsrc=0.5*sin(2*PI*1000*t)*between(mod(t\\,0.5)\\,0.06\\,0.09):s=44100:d=5", &p]);
    let s = spectrum(p, 24, 10).unwrap();
    for hit in 0..10 {
        assert!(s.frames[hit * 5 * 24 + 12] >= 128, "hit {hit} missed");
    }
}

/// An ID3v2.4 tag of `body` bytes that look like nothing.
fn id3(body: usize) -> Vec<u8> {
    let mut tag = vec![b'I', b'D', b'3', 4, 0, 0];
    tag.extend([21, 14, 7, 0].map(|shift| (body >> shift) as u8 & 0x7f));
    tag.extend(std::iter::repeat_n(0xAA, body));
    tag
}

#[test]
fn spectrum_skips_several_id3v2_tags_in_a_row() {
    let dir = Dir::new("tags");
    let p = dir.file("in.mp3");
    let mut bytes = [id3(2_900_000), id3(2_900_000)].concat();
    bytes.extend(burst(&dir));
    std::fs::write(&p, bytes).unwrap();
    let s = spectrum(p, 24, 10).unwrap();
    assert!(onset(&s).abs_diff(550) <= 1, "{}", onset(&s));
}

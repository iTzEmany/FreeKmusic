use metadata_god::api::spectrum::{spectrum, Spectrum};

fn path(name: &str) -> String {
    format!("{}/tests/fixtures/{name}", env!("CARGO_MANIFEST_DIR"))
}

/// A file of this test binary's own temp dir; names are unique per test.
fn tmp(name: &str) -> String {
    format!("{}/spectrum-{name}", env!("CARGO_TARGET_TMPDIR"))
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
        assert!(s.frames.iter().any(|&v| v > 128), "{name} is silent");
    }
}

/// 1 kHz lies in band floor(24 * ln(1000/40) / ln(16000/40)) = 12.
#[test]
fn spectrum_a_1khz_sine_lights_its_band() {
    let p = tmp("sine.wav");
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
    let p = tmp("silence.wav");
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
    let empty = tmp("empty.mp3");
    std::fs::write(&empty, b"").unwrap();
    let opus = tmp("tone.opus");
    ffmpeg(&["-f", "lavfi", "-i", "sine=duration=2", "-c:a", "libopus", &opus]);
    let webm = tmp("tone.webm");
    ffmpeg(&["-f", "lavfi", "-i", "sine=duration=2", "-c:a", "libopus", &webm]);
    for p in [empty, opus, webm, "/no/such/file.mp3".to_string()] {
        assert!(spectrum(p.clone(), 24, 10).is_err(), "{p}");
    }
}

/// Errors and partial results are fine; a panic fails the test.
#[test]
fn spectrum_truncated_and_garbage_input_never_panic() {
    for name in ["tones.mp3", "tones2.flac", "sweep.m4a", "sweep.wav", "noise.ogg"] {
        let bytes = std::fs::read(path(name)).unwrap();
        let p = tmp(&format!("cut-{name}"));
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
        let p = tmp("junk.bin");
        let mut bytes = head.to_vec();
        bytes.extend((0..8192u32).map(|i| (i.wrapping_mul(2_654_435_761) >> 13) as u8));
        std::fs::write(&p, bytes).unwrap();
        let _ = spectrum(p, 24, 10);
    }
}

/// The limit holds on the decoded samples, also when the header states no duration.
#[test]
fn spectrum_over_30_minutes_is_refused_even_without_a_stated_duration() {
    let p = tmp("long.flac");
    // Written to a pipe, FLAC cannot go back and fill in its sample count.
    let out = std::fs::File::create(&p).unwrap();
    let status = std::process::Command::new("ffmpeg")
        .args(["-v", "error", "-f", "lavfi", "-i", "anullsrc=r=8000:cl=mono", "-t", "1801", "-f", "flac", "pipe:1"])
        .stdout(out)
        .status()
        .unwrap();
    assert!(status.success());
    let err = spectrum(p.clone(), 24, 10).err().expect("accepted");
    std::fs::remove_file(p).unwrap();
    assert!(err.to_string().contains("30 minutes"), "{err}");
}

import '../../data/db/app_database.dart';
import 'audio_backend.dart';

/// The part of [t]'s file that plays (D-1062): null for a track without a trim, so it takes the plain path.
Clip? clipOf(Track t) =>
    t.trimStartMs == null && t.trimEndMs == null ? null : Clip(startMs: t.trimStartMs ?? 0, endMs: t.trimEndMs);

/// Length of the part played under [clip] of a file of [fileMs] (0 = unknown).
int clipLengthMs(Clip clip, int fileMs) {
  final end = clip.endMs ?? fileMs;
  return end > 0 ? (end - clip.startMs).clamp(0, end) : 0;
}

/// A position saved in the file's own timeline (absolute) as a position of the played part; 0 when it is outside it (R-390).
Duration inClip(Duration absolute, Clip? clip, int fileMs) {
  if (clip == null) return absolute;
  final rel = absolute.inMilliseconds - clip.startMs;
  final length = clipLengthMs(clip, fileMs);
  return rel < 0 || (length > 0 && rel >= length) ? Duration.zero : Duration(milliseconds: rel);
}

/// The saved place of [t] as a time of the part that plays (what its row length and bar are of); 0 outside it.
int resumeInPartMs(Track t) {
  final rel = (t.resumePositionMs ?? 0) - (t.trimStartMs ?? 0);
  return rel < 0 ? 0 : rel;
}

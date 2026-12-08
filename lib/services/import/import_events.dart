const _tagPrefix = 'import:';
String importTag(int importId, int rowIndex) =>
    '$_tagPrefix$importId:$rowIndex';

/// `(importId, rowIndex)` of a download tag made by [importTag], else null.
(int, int)? parseImportTag(String? tag) {
  if (tag == null || !tag.startsWith(_tagPrefix)) return null;
  final parts = tag.substring(_tagPrefix.length).split(':');
  if (parts.length != 2) return null;
  final a = int.tryParse(parts[0]), b = int.tryParse(parts[1]);
  return a == null || b == null ? null : (a, b);
}

enum ImportEventKind {
  planned,
  rateLimited,
  network,
  toolMissing,
  toolOutdated,
  failing,
  completed,
}

class ImportEvent {
  const ImportEvent(this.kind, this.importId);

  final ImportEventKind kind;
  final int importId;
}

/// What the engine is doing on one row that no status in the database says:
/// searching it, or putting the playlist's tags and cover on the file.
enum ImportStepKind { searching, enriching }

/// The rows in a step, by (import id, row index).
typedef ImportSteps = Map<(int, int), ImportStepKind>;

/// The engine waits before it tries again: YouTube asked to slow down
/// ([ImportEventKind.rateLimited]) or the network is gone ([ImportEventKind.network]).
typedef ImportWait = ({ImportEventKind reason, DateTime until});

/// A downloaded file this far (ms) from the CSV length is asked about.
const durationMismatchMs = 10000;

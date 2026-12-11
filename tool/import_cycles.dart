// Import-graph and size measures for the architecture ratchet (F-108, F-915, F-1112).
// `dart run tool/import_cycles.dart`        prints the cycle counts (files, services/ folders).
// `dart run tool/import_cycles.dart --all`  prints every finding as `<rule> <path> <value>` lines
//                                           (the format of test/architecture/ratchet_exceptions.txt).
// Pure Dart, no package: imports are parsed with a regex.
import 'dart:io';

const layers = ['core', 'data', 'services', 'providers', 'ui'];
final _import = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''', multiLine: true);

bool isGenerated(String p) =>
    p.endsWith('.g.dart') ||
    p.endsWith('.freezed.dart') ||
    p.contains('lib/l10n/app_localizations');

/// Non-generated lib/ files, forward-slash paths, sorted.
List<String> libFiles() => [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File && f.path.endsWith('.dart') && !isGenerated(f.path.replaceAll(r'\', '/')))
          f.path.replaceAll(r'\', '/'),
    ]..sort();

String _normalize(String p) {
  final out = <String>[];
  for (final s in p.split('/')) {
    if (s == '..') {
      if (out.isNotEmpty) out.removeLast();
    } else if (s != '.' && s.isNotEmpty) {
      out.add(s);
    }
  }
  return out.join('/');
}

/// file -> imported lib/ files (package:codecore/ and relative; other packages ignored).
Map<String, Set<String>> importGraph(Map<String, String> src) {
  final g = <String, Set<String>>{};
  for (final e in src.entries) {
    final dir = e.key.substring(0, e.key.lastIndexOf('/'));
    final deps = g[e.key] = {};
    for (final m in _import.allMatches(e.value)) {
      final u = m.group(1)!;
      String? t;
      if (u.startsWith('package:codecore/')) {
        t = 'lib/${u.substring('package:codecore/'.length)}';
      } else if (!u.contains(':')) {
        t = _normalize('$dir/$u');
      }
      if (t != null && src.containsKey(t) && t != e.key) deps.add(t);
    }
  }
  return g;
}

/// (strongly connected components with more than one node, edges inside them) by Tarjan.
(int, int) cycleCount(Map<String, Set<String>> g) {
  var index = 0, count = 0;
  final comp = <String, int>{};
  final sizes = <int>[];
  final idx = <String, int>{}, low = <String, int>{}, onStack = <String>{}, stack = <String>[];
  void visit(String v) {
    idx[v] = low[v] = index++;
    stack.add(v);
    onStack.add(v);
    for (final w in g[v] ?? const <String>{}) {
      if (!idx.containsKey(w)) {
        visit(w);
        low[v] = low[v]! < low[w]! ? low[v]! : low[w]!;
      } else if (onStack.contains(w)) {
        low[v] = low[v]! < idx[w]! ? low[v]! : idx[w]!;
      }
    }
    if (low[v] == idx[v]) {
      var size = 0;
      String w;
      do {
        w = stack.removeLast();
        onStack.remove(w);
        comp[w] = sizes.length;
        size++;
      } while (w != v);
      sizes.add(size);
      if (size > 1) count++;
    }
  }

  for (final v in g.keys) {
    if (!idx.containsKey(v)) visit(v);
  }
  var edges = 0;
  for (final e in g.entries) {
    for (final w in e.value) {
      if (comp[e.key] == comp[w] && sizes[comp[w]!] > 1) edges++;
    }
  }
  return (count, edges);
}

/// services/`dir` graph: one node per sub-folder of lib/services.
Map<String, Set<String>> serviceFolderGraph(Map<String, Set<String>> files) {
  String? folder(String p) {
    final s = p.split('/');
    return s.length > 3 && s[1] == 'services' ? s[2] : null;
  }

  final g = <String, Set<String>>{};
  for (final e in files.entries) {
    final a = folder(e.key);
    if (a == null) continue;
    final deps = g.putIfAbsent(a, () => {});
    for (final t in e.value) {
      final b = folder(t);
      if (b != null && b != a) deps.add(b);
    }
  }
  return g;
}

int _layer(String p) => layers.indexOf(p.split('/')[1]);

/// Length in lines of each `build(` method; returns the longest per file.
int longestBuild(String s) {
  var best = 0;
  for (final m in RegExp(r'\b(?:Widget|PreferredSizeWidget) build\(').allMatches(s)) {
    var i = m.end, depth = 1;
    while (i < s.length && depth > 0) {
      final c = s[i++];
      if (c == '(') depth++;
      if (c == ')') depth--;
    }
    while (i < s.length && s[i].trim().isEmpty) {
      i++;
    }
    // shortcut: braces inside string literals/comments are not masked; fine unless a build holds an unbalanced one.
    final arrow = s.startsWith('=>', i);
    var d = 0;
    var j = i;
    for (; j < s.length; j++) {
      final c = s[j];
      if (c == '{' || c == '(' || c == '[') d++;
      if (c == '}' || c == ')' || c == ']') {
        d--;
        if (!arrow && d == 0) break;
      }
      if (arrow && d == 0 && c == ';') break;
    }
    final lines = '\n'.allMatches(s.substring(m.start, j.clamp(0, s.length))).length + 1;
    if (lines > best) best = lines;
  }
  return best;
}

final _muteCatch = RegExp(r'catch\s*\(\s*\w+\s*(?:,\s*\w+\s*)?\)\s*\{(?:\s|//[^\n]*)*\}');

int unloggedUnawaited(String s) {
  var n = 0;
  for (final m in RegExp(r'\bunawaited\(').allMatches(s)) {
    var i = m.end, depth = 1;
    while (i < s.length && depth > 0) {
      final c = s[i++];
      if (c == '(') depth++;
      if (c == ')') depth--;
    }
    if (!s.substring(m.start, i).contains('catchError')) n++;
  }
  return n;
}

final _fixedWait = RegExp(r'\.delayed\(\s*(?:const\s+)?Duration\(\s*(milliseconds|seconds):\s*(\d+)\s*[,)]');
final _rawTemp = RegExp(r'systemTemp\.createTemp(?:Sync)?\(');
final _rawDelete = RegExp(r'\.delete(?:Sync)?\(\s*recursive:\s*true');

/// Fixed `Future.delayed` of >= 40 ms with a literal Duration (milliseconds/seconds), unless labelled
/// `// negative wait` / `// fixed wait:` on the line or the one above. One line only: multi-line calls are not seen.
int fixedWaits(String s) {
  final lines = s.split('\n');
  var n = 0;
  for (var i = 0; i < lines.length; i++) {
    final m = _fixedWait.firstMatch(lines[i]);
    if (m == null) continue;
    final ms = int.parse(m[2]!) * (m[1] == 'seconds' ? 1000 : 1);
    final label = RegExp(r'// (negative wait|fixed wait:)');
    if (ms >= 40 && !label.hasMatch(lines[i]) && !(i > 0 && label.hasMatch(lines[i - 1]))) n++;
  }
  return n;
}

int rawDeletes(String s) => _rawDelete.allMatches(s).length;

int rawTemps(String s) => _rawTemp.allMatches(s).length;

/// Test-side rules over test/ (not lib/): `test-fixed-wait`, `test-raw-delete`, `test-raw-temp`.
void scanTests(void Function(String rule, String path, int v) put) {
  for (final e in Directory('test').listSync(recursive: true)) {
    if (e is! File || !e.path.endsWith('.dart')) continue;
    final f = e.path.replaceAll('\\', '/');
    final s = e.readAsStringSync();
    if (!f.startsWith('test/live/') && f != 'test/support/wait_until.dart') put('test-fixed-wait', f, fixedWaits(s));
    if (!f.startsWith('test/support/')) {
      put('test-raw-delete', f, rawDeletes(s));
      put('test-raw-temp', f, rawTemps(s));
    }
  }
}

/// Every finding as `<rule> <path>` -> value. A fixed finding disappears; the test compares with the exceptions list.
Map<String, int> scan() {
  final files = libFiles();
  final src = {for (final f in files) f: File(f).readAsStringSync()};
  final graph = importGraph(src);
  final out = <String, int>{};
  void put(String rule, String path, int v) {
    if (v > 0) out['$rule $path'] = v;
  }

  for (final f in files) {
    final s = src[f]!;
    final l = _layer(f);
    if (l >= 0) {
      put('layer', f, graph[f]!.where((t) => _layer(t) > l).length);
    }
    final lines = '\n'.allMatches(s).length + (s.endsWith('\n') ? 0 : 1);
    if (lines > 600) put('size', f, lines);
    final b = longestBuild(s);
    if (b > 150) put('build', f, b);
    put('mute-catch', f, _muteCatch.allMatches(s).length);
    put('unawaited', f, unloggedUnawaited(s));
    if (!f.startsWith('lib/data/settings/')) {
      put('prefs', f, 'SharedPreferences.getInstance()'.allMatches(s).length);
    }
  }
  scanTests(put);
  // Ratchet on edges inside cycles: it also rises when a cycle grows, not only when a new one appears.
  put('cycles-files', 'lib', cycleCount(graph).$2);
  put('cycles-folders', 'lib/services', cycleCount(serviceFolderGraph(graph)).$2);
  return out;
}

void main(List<String> args) {
  final r = scan();
  if (args.contains('--all')) {
    for (final k in r.keys.toList()..sort()) {
      stdout.writeln('$k ${r[k]}');
    }
    return;
  }
  final f = importGraph({for (final p in libFiles()) p: File(p).readAsStringSync()});
  final d = cycleCount(serviceFolderGraph(f)), c = cycleCount(f);
  stdout.writeln('import cycles between files: ${c.$1} (${c.$2} edges inside them)');
  stdout.writeln('import cycles between services/ folders: ${d.$1} (${d.$2} edges inside them)');
}

#!/usr/bin/env python3
"""One place per version (F-519): pubspec.yaml `version` is the app version, .fvmrc the Flutter one.
Fails when kAppVersion drifts from pubspec, or a workflow pins Flutter by hand again."""
import glob, re, sys


def unpinned_actions(text):
    """flutter-action steps (uses: line + its `with:` block) lacking `flutter-version-file: .fvmrc`."""
    out = []
    for m in re.finditer(r'uses: subosito/flutter-action@.*\n((?:\s+(?:with:|[\w-]+:).*\n?)*)', text):
        if 'flutter-version-file: .fvmrc' not in m.group(1):
            out.append(m.group(0).splitlines()[0].strip())
    return out


assert unpinned_actions('- uses: subosito/flutter-action@abc\n  with:\n    channel: stable\n') and \
    not unpinned_actions('- uses: subosito/flutter-action@abc\n  with:\n    flutter-version-file: .fvmrc\n    channel: stable\n')
bad = []
pub = re.search(r'^version:\s*([0-9.]+)', open('pubspec.yaml').read(), re.M).group(1)
app = re.search(r"kAppVersion = '([^']+)'", open('lib/core/app_info.dart').read()).group(1)
if pub != app:
    bad.append(f'kAppVersion {app} != pubspec.yaml {pub}')
if not re.search(r'"flutter":\s*"\d+\.\d+\.\d+"', open('.fvmrc').read()):
    bad.append('.fvmrc has no "flutter": "x.y.z"')
for f in glob.glob('.github/workflows/*.yml'):
    if re.search(r'^\s*(flutter-version:|FLUTTER_VERSION:)', open(f).read(), re.M):
        bad.append(f'{f}: Flutter version written by hand, use flutter-version-file: .fvmrc')
    if unpinned_actions(open(f).read()):
        bad.append(f'{f}: flutter-action step without flutter-version-file: .fvmrc')
print('\n'.join(bad) or 'ok')
sys.exit(1 if bad else 0)

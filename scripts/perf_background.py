#!/usr/bin/env python3
"""Background consumption on a real phone (F-1663): CPU, RAM, wakelocks, services, alarms, jobs, estimated mAh.

Protocol: docs/storico/refactor/giro-natale/analisi.md, «Protocollo di misura». Uses the .perf app (own data).
S0 warm-up (2 min, discarded), S1 sound with screen off (2 x 10 min), S2 paused in background with
screen off (2 x 8), S3 player open at minimum brightness (1 x 5, only CPU and PSS). The phone is
unplugged for the battery stats (`dumpsys battery unplug`); battery state, stay_on_while_plugged_in,
screen_off_timeout and brightness are restored at the end, also on error, Ctrl-C and SIGTERM.

    scripts/perf_background.py --selftest
    scripts/perf_background.py <adb-id> --label prima [--apk X.apk] [--no-push] [--scenarios S1,S2,S3] [--scale 1]
    scripts/perf_background.py <adb-id> --label prova --scale 0.1 --scenarios S2     # short try

Output: build/perf/background-<label>.json and .md (rewritten after every run). A full run takes about
43 minutes of waiting at --scale 1 (2 + 20 + 16 + 5) plus ~5 s of setup per run; with --no-push and an
installed APK the rest is a few minutes. PERF_UNLOCK (see perf_device.py) unlocks the phone after screen-off.
"""
import argparse
import hashlib
import json
import os
import re
import signal
import statistics
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from perf_device import Device, build, PKG, ROOT, REMOTE, ACTIVITY, wait_for

# name: (minutes, runs, playing, paused, screen_off, only cpu+pss)
SCENARIOS = {
    'S1': (10, 2, True, False, True, False),
    'S2': (8, 2, True, True, True, False),
    'S3': (5, 1, True, False, False, True),
}
WARMUP_MIN = 2
# (namespace, key); screen_brightness_mode is saved too: auto mode would override the minimum brightness.
SETTINGS = (('global', 'stay_on_while_plugged_in'), ('system', 'screen_off_timeout'),
            ('system', 'screen_brightness'), ('system', 'screen_brightness_mode'))


# ---------- parsers (pure) ----------

def parse_stat(line):
    """(comm, utime+stime ticks) from a /proc/<pid>/stat line; comm may contain spaces and parentheses."""
    head, _, tail = line.strip().rpartition(')')
    comm = head.partition('(')[2]
    f = tail.split()  # f[0] is the state, field 14 (utime) is f[11]
    return comm, int(f[11]) + int(f[12])


def parse_task_stats(text):
    """{tid: (comm, ticks)} from the concatenated /proc/<pid>/task/*/stat output."""
    out = {}
    for line in text.splitlines():
        if line.strip() and ')' in line:
            try:
                out[int(line.split()[0])] = parse_stat(line)
            except (ValueError, IndexError):
                pass
    return out


def cpu_pct(ticks0, ticks1, seconds):
    return (ticks1 - ticks0) / 100 / seconds * 100


def hot_threads(t0, t1, seconds, n=5):
    rows = [(cpu_pct(t0.get(tid, (c, 0))[1], tk, seconds), c) for tid, (c, tk) in t1.items()]
    return [{'thread': c, 'cpu': round(p, 2)} for p, c in sorted(rows, reverse=True)[:n]]


def parse_meminfo(text):
    """PSS and the App Summary rows, in kB."""
    def grab(rx):
        m = re.search(rx, text, re.M)
        return int(m.group(1)) if m else None
    return {
        'pss': grab(r'TOTAL PSS:\s*(\d+)') or grab(r'^\s*TOTAL\s+(\d+)'),
        'java': grab(r'Java Heap:\s+(\d+)'),
        'native': grab(r'Native Heap:\s+(\d+)'),
        'graphics': grab(r'Graphics:\s+(\d+)'),
    }


def app_uid(text, pkg=PKG):
    """«u0a662» from `pm list packages -U` (batterystats names the uids that way); None when absent."""
    m = re.search(rf'^package:{re.escape(pkg)} uid:(\d+)', text, re.M)
    return f'u0a{int(m.group(1)) - 10000}' if m else None


def parse_batterystats(text, uid):
    """Estimated power (mAh) of [uid] (the list holds every app, biggest first), cpu/wake/wifi parts, partial wake locks."""
    out = {'mah': None, 'cpu': None, 'wake': None, 'wifi': None, 'estimated': [], 'wakelocks': []}
    lines = text.splitlines()
    for i, l in enumerate(lines):
        if 'Estimated power use' in l:
            out['estimated'] = [x.strip() for x in lines[i:i + 8] if x.strip()][:8]
            for x in lines[i + 1:]:
                if not x.strip():
                    break
                m = re.search(rf'Uid {re.escape(uid)}:\s*([\d.]+)\s*(?:\(([^)]*)\))?', x)
                if m:
                    out['mah'] = float(m.group(1))
                    for k, v in re.findall(r'(\w+)=([\d.]+)', m.group(2) or ''):
                        if k in ('cpu', 'wake', 'wifi'):
                            out[k] = float(v)
                    break
        if l.strip() == f'{uid}:':  # the app's own block, up to the next uid: system wake locks are not ours
            indent = len(l) - len(l.lstrip())
            for x in lines[i + 1:]:
                if x.strip() and len(x) - len(x.lstrip()) <= indent:
                    break
                if x.strip().startswith('Wake lock ') and ' partial' in x:
                    out['wakelocks'].append(x.strip())
    return out


def held_wakelocks(text, uid):
    """Wake locks of [uid] in `dumpsys power`: they carry the number (own uid or WorkSource), not the package name."""
    n = 10000 + int(uid[3:])
    return [l.strip() for l in text.splitlines() if 'WAKE_LOCK' in l and re.search(rf'(uid=|WorkSource\{{){n}\b', l)]


def grep_ctx(text, needle='freekmusic', after=6, cap=40):
    """Like `grep -A<after> needle`, capped."""
    lines, keep, out = text.splitlines(), 0, []
    for l in lines:
        if needle in l:
            keep = after + 1
        if keep:
            out.append(l.strip())
            keep -= 1
    return out[:cap]


def playback_state(text, pkg=PKG):
    """3 playing, 2 paused, None unknown: the session of [pkg] in `dumpsys media_session` (other apps have theirs)."""
    m = re.search(rf'package={re.escape(pkg)}\s(?:(?!package=).)*?state=PlaybackState \{{state=(\d+)', text, re.S)
    return int(m.group(1)) if m else None


def spread_pct(values):
    """|a-b| / median * 100 for two runs; None when there are not two usable values."""
    v = [x for x in values if x is not None]
    if len(v) < 2:
        return None
    med = statistics.median(v)
    return abs(max(v) - min(v)) / med * 100 if med else 0.0


# ---------- phone state ----------

def save_state(dev):
    """Current value of each setting; None = the key does not exist (`settings get` prints «null»)."""
    out = {}
    for ns, key in SETTINGS:
        v = dev.sh(f'settings get {ns} {key}').strip()
        out[(ns, key)] = None if v in ('', 'null') else v
    return out


def restore_state(dev, saved, unplugged):
    """Every step on its own: a failure on one must not skip the others. Returns the error messages."""
    errors = []
    steps = []
    if unplugged:
        steps.append(('battery reset', lambda: dev.sh('dumpsys battery reset')))
    for (ns, key), v in (saved or {}).items():
        if v is None:
            steps.append((f'delete {key}', lambda ns=ns, key=key: dev.sh(f'settings delete {ns} {key}')))
        else:
            steps.append((f'put {key}', lambda ns=ns, key=key, v=v: dev.sh(f'settings put {ns} {key} {v}')))
    for name, fn in steps:
        try:
            fn()
        except Exception as e:  # reported, restore goes on
            errors.append(f'{name}: {e}')
    return errors


class AppDied(RuntimeError):
    pass


class WrongState(RuntimeError):
    """The scenario is not what it claims (music, screen, foreground): the run must not enter the median."""


def state_errors(power, activities, media, paused, screen_off, pkg=PKG):
    out = []
    m = re.search(r'^\s*mWakefulness=(\w+)', power, re.M)
    if not m or (m.group(1) == 'Awake') == screen_off:
        out.append(f'screen {m.group(1) if m else "unknown"}, expected {"off" if screen_off else "on"}')
    front = any(pkg + '/' in l for l in activities.splitlines() if 'mResumedActivity' in l)
    if paused and front:
        out.append('app in front, expected in background')
    if not screen_off and not front:
        out.append('app not in front')
    state, want = playback_state(media, pkg), 2 if paused else 3
    if state != want:
        out.append(f'playback state {state}, expected {want}')
    return out


def check_state(dev, when, paused, screen_off):
    errs = state_errors(dev.sh('dumpsys power', check=False), dev.sh('dumpsys activity activities', check=False),
                        dev.sh('dumpsys media_session', check=False), paused, screen_off)
    if errs:
        raise WrongState(f'{when}: ' + '; '.join(errs))


def pid_of(dev):
    out = dev.sh(f'pidof {PKG}', check=False).strip().split()
    return out[0] if out else None


def check_pid(dev, pid0, when):
    now = pid_of(dev)
    if now != pid0:
        raise AppDied(f'app pid changed {when}: {pid0} -> {now} (the app died or restarted)')


def read_stats(dev, pid):
    t = time.monotonic()
    main = dev.sh(f'cat /proc/{pid}/stat')
    tasks = dev.sh(f'cat /proc/{pid}/task/*/stat', check=False)
    return t, parse_stat(main)[1], parse_task_stats(tasks)


def dumps(dev, uid):
    return {
        'services': grep_ctx(dev.sh(f'dumpsys activity services {PKG}', check=False), 'ServiceRecord', 8),
        'alarms': grep_ctx(dev.sh('dumpsys alarm', check=False), 'freekmusic', 6),
        'jobs': grep_ctx(dev.sh('dumpsys jobscheduler', check=False), 'freekmusic', 4),
        'wakelocks_power': held_wakelocks(dev.sh('dumpsys power', check=False), uid),
    }


def measure(dev, name, scale, wake, sleep=time.sleep, setup=None):
    """One run of a scenario. Waits are deadline based: the scenario lasts exactly minutes*scale."""
    minutes, _, playing, paused, screen_off, light = SCENARIOS[name]
    dur = minutes * 60 * scale
    wake()
    dev.sh(f'am force-stop {PKG}')
    sleep(2)
    dev.sh(f'am start -W -n {ACTIVITY}')
    sleep(3)
    if setup:
        setup(name)
    sleep(2)  # the screen goes Awake -> Dozing -> Asleep
    check_state(dev, 'start', paused, screen_off)
    uid = app_uid(dev.sh(f'pm list packages -U {PKG}'))
    if not uid:
        raise RuntimeError(f'uid of {PKG} not found')
    dev.sh('dumpsys batterystats --reset')
    pid = pid_of(dev)
    if not pid:
        raise AppDied('app not running at the start of the scenario')
    t0, ticks0, tasks0 = read_stats(dev, pid)
    end = t0 + dur
    run = {'scenario': name, 'seconds': dur, 'pid': pid, 'mid': None}
    sleep(max(0, t0 + dur / 2 - time.monotonic()))
    check_pid(dev, pid, 'mid-scenario')
    check_state(dev, 'mid-scenario', paused, screen_off)
    if not light:
        run['mid'] = dumps(dev, uid)
    sleep(max(0, end - time.monotonic()))
    t1, ticks1, tasks1 = read_stats(dev, pid)
    # Right after the CPU window: the dumps below cost energy too and must stay out of the mAh.
    stats = '' if light else dev.sh(f'dumpsys batterystats {PKG}')
    check_pid(dev, pid, 'at the end')
    check_state(dev, 'at the end', paused, screen_off)
    secs = t1 - t0
    run['measured_seconds'] = round(secs, 1)
    run['cpu_pct'] = round(cpu_pct(ticks0, ticks1, secs), 3)
    run['threads'] = hot_threads(tasks0, tasks1, secs)
    run['meminfo'] = parse_meminfo(dev.sh(f'dumpsys meminfo {PKG}'))
    if not light:
        run['end'] = dumps(dev, uid)
        run['battery'] = parse_batterystats(stats, uid)
    return run


def switch_is_off(xml, label):
    """True only when the switch called [label] is in the uiautomator dump and not checked."""
    return any((n.get('content-desc') or n.get('text') or '').startswith(label) and n.get('checked') == 'false'
               for n in ET.fromstring(xml).iter('node') if 'Switch' in n.get('class', ''))


# ---------- report ----------

def med(vals):
    v = [x for x in vals if x is not None]
    return statistics.median(v) if v else None


def fmt(x, nd=2):
    return '-' if x is None else f'{x:.{nd}f}'


def metrics(r):
    b = r.get('battery') or {}
    m = r.get('meminfo') or {}
    return {'cpu %': r.get('cpu_pct'), 'PSS MB': m.get('pss') and m['pss'] / 1024,
            'Java MB': m.get('java') and m['java'] / 1024, 'Native MB': m.get('native') and m['native'] / 1024,
            'Graphics MB': m.get('graphics') and m['graphics'] / 1024,
            'mAh est.': b.get('mah'), 'cpu mAh': b.get('cpu'), 'wake mAh': b.get('wake'), 'wifi mAh': b.get('wifi')}


def render_md(data):
    out = [f"# Background consumption «{data['label']}»", '',
           f"Phone {data['device']}, package {PKG}, scale {data['scale']}. mAh are estimates from the power profile "
           '(relative comparison only). Spread >= 10 % = not conclusive: repeat.',
           'Environment: ' + ', '.join(f'{k} {v}' for k, v in data.get('env', {}).items()), '']
    for name in SCENARIOS:
        runs = [r for r in data['runs'] if r['scenario'] == name]
        if not runs:
            continue
        ok = [r for r in runs if not r.get('error')]
        cols = list(metrics(ok[0]) if ok else {})
        out += [f'## {name} ({SCENARIOS[name][0]} min x {SCENARIOS[name][1]})', '']
        if cols:
            out += ['| run | ' + ' | '.join(cols) + ' |', '|---|' + '---|' * len(cols)]
            ms = [metrics(r) for r in ok]
            for i, m in zip([r.get('run', n) for n, r in enumerate(ok, 1)], ms):
                out.append(f'| {i} | ' + ' | '.join(fmt(m[c]) for c in cols) + ' |')
            out.append('| median | ' + ' | '.join(fmt(med([m[c] for m in ms])) for c in cols) + ' |')
            if len(ms) > 1:
                out.append('| difference | ' + ' | '.join(
                    fmt(abs(ms[0][c] - ms[1][c]) if None not in (ms[0][c], ms[1][c]) else None) for c in cols) + ' |')
                out.append('| spread % | ' + ' | '.join(fmt(spread_pct([m[c] for m in ms]), 1) for c in cols) + ' |')
                for c in ('cpu %', 'PSS MB', 'mAh est.'):
                    sp = spread_pct([m[c] for m in ms])
                    if sp is not None and sp >= 10:
                        out.append(f'\n{c} spread {sp:.1f} % >= 10 %: **not conclusive**, repeat the scenario.')
        if len(ok) < SCENARIOS[name][1]:
            out.append(f'\n{len(ok)} valid runs of {SCENARIOS[name][1]}: **not conclusive**, repeat the scenario.')
        for i, r in enumerate(runs, 1):
            if r.get('error'):
                out.append(f'\nRun {r.get("run", i)} FAILED: {r["error"]}')
        if ok:
            r = ok[-1]
            out += ['', 'Hottest threads (last run): ' + ', '.join(f"{t['thread']} {t['cpu']}%" for t in r['threads'])]
            for key, title in (('services', 'Services'), ('alarms', 'Alarms'), ('jobs', 'Jobs'),
                               ('wakelocks_power', 'Wakelocks (dumpsys power)')):
                lines = (r.get('end') or {}).get(key)
                if lines is not None:
                    out += ['', f'{title} at the end (last run):', '```', *(lines or ['(none)']), '```']
            wl = (r.get('battery') or {}).get('wakelocks')
            if wl is not None and 'battery' in r:
                out += ['', 'Partial wake locks (batterystats):', '```', *(wl or ['(none)']), '```']
        out.append('')
    return '\n'.join(out)


def write_outputs(data, outdir):
    os.makedirs(outdir, exist_ok=True)
    base = os.path.join(outdir, f"background-{data['label']}")
    for ext, text in (('.json', json.dumps(data, indent=2, ensure_ascii=False)), ('.md', render_md(data))):
        with open(base + ext + '.tmp', 'w', encoding='utf-8') as f:
            f.write(text)
        os.replace(base + ext + '.tmp', base + ext)
    return base


# ---------- main ----------

def selftest():
    stat = '1234 (com.freekmusic (x)) S 1 2 3 4 5 6 7 8 9 10 111 22 0 0 20 0 30 0 1 2'
    sw = '<h><node class="android.widget.Switch" content-desc="Autori e produttori&#10;x" checked="%s"/></h>'
    assert switch_is_off(sw % 'false', 'Autori e produttori') and not switch_is_off(sw % 'true', 'Autori e produttori')
    assert not switch_is_off('<h/>', 'Autori e produttori')
    assert parse_stat(stat) == ('com.freekmusic (x)', 133), parse_stat(stat)
    tasks = parse_task_stats(stat + '\n77 (raster) S 1 2 3 4 5 6 7 8 9 10 5 5 0 0\n')
    assert tasks[77] == ('raster', 10) and len(tasks) == 2
    assert abs(cpu_pct(100, 160, 30) - 2.0) < 1e-9
    assert hot_threads({77: ('raster', 10)}, {77: ('raster', 40), 1234: ('main', 3)}, 10)[0] == {'thread': 'raster', 'cpu': 3.0}
    mem = ('** MEMINFO in pid 1 [x] **\n App Summary\n Java Heap:     9120\n Native Heap:    20480\n'
           ' Graphics:     3000\n TOTAL PSS:   99123            TOTAL SWAP PSS:        5\n')
    assert parse_meminfo(mem) == {'pss': 99123, 'java': 9120, 'native': 20480, 'graphics': 3000}
    assert parse_meminfo('TOTAL     4242   x')['pss'] == 4242
    bs = ('  Estimated power use (mAh):\n    Capacity: 4920, Computed drain: 1.5\n'
          '    Uid u0a133: 1.13 ( ) Including smearing: 1.83\n    Uid u0a226: 0.123 ( cpu=0.100 wake=0.020 wifi=0.003 ) Including smearing: 0.2\n'
          '\n  1000:\n    Wake lock *alarm*: 5ms partial (1 times)\n  u0a226:\n    Wake lock AudioMix: 1m 2s partial (3 times) realtime\n'
          '    Wake lock idle realtime\n  u0a227:\n    Wake lock other: 1s partial (1 times)\n')
    assert app_uid(f'package:{PKG} uid:10226\n') == 'u0a226' and app_uid('') is None
    assert parse_batterystats(bs, 'u0a22')['mah'] is None
    p = parse_batterystats(bs, 'u0a226')
    assert (p['mah'], p['cpu'], p['wake'], p['wifi']) == (0.123, 0.1, 0.02, 0.003), p
    assert p['wakelocks'] == ['Wake lock AudioMix: 1m 2s partial (3 times) realtime'], p['wakelocks']
    pw = ("  PARTIAL_WAKE_LOCK 'AudioMix' ACQ=-1s (uid=1041 ws=WorkSource{10226})\n"
          "  PARTIAL_WAKE_LOCK 'a' ACQ=-1s (uid=10226 pid=1)\n  PARTIAL_WAKE_LOCK 'b' ACQ=-1s (uid=102261 pid=2)\n")
    assert len(held_wakelocks(pw, 'u0a226')) == 2
    assert grep_ctx('a\nxfreekmusicx\nb\nc\nd', after=1) == ['xfreekmusicx', 'b']
    ms = ('    package=other.app\n      state=PlaybackState {state=2, position=1}\n'
          f'    package={PKG}\n      flags=7\n      state=PlaybackState {{state=3, position=1}}\n')
    assert playback_state(ms) == 3 and playback_state('') is None
    assert playback_state(f'    package={PKG}\n      state=null\n    package=b\n      state=PlaybackState {{state=3}}') is None
    home, front = '  mResumedActivity: x com.miui.home/.L t1', f'  mResumedActivity: x {PKG}/a.Main t2'
    play, stop = (f'package={PKG}\nstate=PlaybackState {{state={n}}}' for n in (3, 2))
    assert state_errors('mWakefulness=Asleep', front, play, False, True) == []
    assert state_errors('mWakefulness=Dozing', home, stop, True, True) == []
    assert state_errors('mWakefulness=Awake', front, play, False, False) == []
    assert len(state_errors('mWakefulness=Awake', front, play, True, True)) == 3
    assert len(state_errors('', home, stop, False, False)) == 3
    assert spread_pct([10, 11]) == (1 / 10.5 * 100) and spread_pct([1]) is None
    # restore: an absent setting is deleted (never written as «null»), battery reset, one failure does not stop the rest
    class Fake:
        def __init__(s, store):
            s.store, s.cmds = store, []
        def sh(s, cmd, check=True):
            s.cmds.append(cmd)
            if cmd.startswith('settings get'):
                return s.store.get(cmd.split()[3], 'null') + '\n'
            if 'settings put system screen_off_timeout' in cmd:
                raise RuntimeError('boom')
            return ''
    f = Fake({'stay_on_while_plugged_in': '3', 'screen_off_timeout': '30000'})
    saved = save_state(f)
    assert saved[('system', 'screen_brightness')] is None and saved[('global', 'stay_on_while_plugged_in')] == '3'
    f.cmds.clear()
    errs = restore_state(f, saved, True)
    assert f.cmds[0] == 'dumpsys battery reset'
    assert 'settings delete system screen_brightness' in f.cmds and not any('null' in c for c in f.cmds)
    assert 'settings put global stay_on_while_plugged_in 3' in f.cmds and len(errs) == 1, (errs, f.cmds)
    # pid change mid-scenario is an explicit error for that run
    class Died(Fake):
        n = 0
        def sh(s, cmd, check=True):
            if cmd.startswith('pidof'):
                Died.n += 1
                return '100\n' if Died.n == 1 else '200\n'
            if cmd.startswith('cat /proc'):
                return stat
            if cmd.startswith('pm list'):
                return f'package:{PKG} uid:10226'
            if cmd == 'dumpsys power':
                return '  mWakefulness=Dozing\n'
            if cmd == 'dumpsys media_session':
                return f'  package={PKG}\n  state=PlaybackState {{state=2}}\n'
            return ''
    clock = [1000.0]
    real_mono = time.monotonic
    time.monotonic = lambda: clock[0]
    try:
        try:
            measure(Died({}), 'S2', 0.01, lambda: None, sleep=lambda s: clock.__setitem__(0, clock[0] + s))
            raise SystemExit('selftest: pid change not detected')
        except AppDied as e:
            assert '100 -> 200' in str(e)
    finally:
        time.monotonic = real_mono
    md = render_md({'label': 'x', 'device': 'd', 'scale': 1, 'runs': [
        {'scenario': 'S2', 'cpu_pct': 1.0, 'threads': [], 'meminfo': {'pss': 2048}, 'battery': {'mah': 0.1, 'wakelocks': []}},
        {'scenario': 'S2', 'cpu_pct': 1.5, 'threads': [], 'meminfo': {'pss': 2048}, 'battery': {'mah': 0.1}},
        {'scenario': 'S2', 'error': 'app pid changed'}]})
    assert 'cpu % spread 40.0 %' in md and 'Run 3 FAILED' in md
    md = render_md({'label': 'x', 'device': 'd', 'scale': 1, 'runs': [{'scenario': 'S2', 'run': 1, 'error': 'boom'},
        {'scenario': 'S2', 'run': 2, 'cpu_pct': 1.0, 'threads': [], 'meminfo': {'pss': 2048}}]})
    assert '1 valid runs of 2' in md and '| 2 | 1.00' in md and 'Run 1 FAILED' in md
    print('selftest ok')


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('device', nargs='?')
    ap.add_argument('--label', default=time.strftime('%Y%m%d-%H%M'))
    ap.add_argument('--apk', help='an APK already built instead of building')
    ap.add_argument('--no-push', action='store_true', help='keep the perf app data (library already scanned)')
    ap.add_argument('--scenarios', default='S1,S2,S3')
    ap.add_argument('--scale', type=float, default=1.0, help='1 = protocol minutes, 0.1 for a short try')
    ap.add_argument('--no-enrich', action='store_true',
                    help='turn background enrichment and credits off in the app at every start: its network retries make S2 noisy')
    ap.add_argument('--selftest', action='store_true')
    args = ap.parse_args()
    if args.selftest:
        return selftest()
    if not args.device:
        sys.exit('device (adb id) required')
    names = [s.strip() for s in args.scenarios.split(',') if s.strip()]
    if not names or any(n not in SCENARIOS for n in names) or args.scale <= 0:
        sys.exit(f'--scenarios: valid are {", ".join(SCENARIOS)}; --scale must be > 0')

    dev = Device(args.device)
    data = {'label': args.label, 'device': args.device, 'scale': args.scale, 'scenarios': names, 'runs': [],
            'restore_errors': []}
    outdir = os.path.join(ROOT, 'build/perf')
    saved, unplugged = None, False
    signal.signal(signal.SIGTERM, lambda *_: sys.exit('SIGTERM'))  # the finally below still runs

    def wake():
        dev.sh('input keyevent KEYCODE_WAKEUP')
        time.sleep(1)
        if 'mIsShowing=true' in dev.sh('dumpsys window policy | grep -A3 KeyguardStateMonitor', check=False):
            cmd = os.environ.get('PERF_UNLOCK')
            if not cmd:
                raise RuntimeError('keyguard up and PERF_UNLOCK not set')
            subprocess.run(cmd, shell=True, check=True)
            time.sleep(1)

    def tap_mini():
        ns = dev.nodes()
        y = next(y for l, c, x, y in ns if l == 'Dispositivi')
        x = next(x for l, c, x, yy in ns if '\n' in l and c in ('android.view.View', 'android.widget.Button')
                 and abs(yy - y) <= 24)
        dev.sh(f'input tap {x // 2} {y}')
        time.sleep(1.5)

    def enrich_off():
        """The perf build turns both switches on at every start: they go off after it, in the app's own settings."""
        dev.tap(r'^Impostazioni$')
        dev.tap(r'^Online e download')
        def switch_off(label):
            dev.tap(rf'^{label}', cls='Switch')
            if not switch_is_off(dev.ui_xml(), label):
                raise RuntimeError(f'«{label}» is still on')

        def scroll():
            dev.sh('input swipe 540 1500 540 700 600')  # out from behind the dock
            time.sleep(1)

        switch_off('Completa da solo i brani nuovi')
        scroll()
        dev.tap(r'^Dati dei brani online')
        scroll()
        switch_off('Autori e produttori dei brani')
        for _ in range(3):
            dev.sh('input keyevent KEYCODE_BACK')
            time.sleep(1)

    def setup(name):
        """Starts playback from the library, then shapes the state the scenario needs."""
        _, _, _, paused, _, light = SCENARIOS[name]
        if args.no_enrich:
            enrich_off()
        dev.tap(r'^Libreria$', cls='Button', last=True)
        dev.tap(r'^Tutto$')
        dev.top()
        dev.tap(r'^Tutti i brani')
        dev.tap(r'^[A-Z].* \d+')
        time.sleep(2)
        if paused:
            dev.sh('input keyevent KEYCODE_MEDIA_PAUSE', check=False)
            time.sleep(1)
        if light:
            tap_mini()
            dev.sh('settings put system screen_brightness_mode 0')
            dev.sh('settings put system screen_brightness 1')
            dev.sh('settings put system screen_off_timeout 900000')  # the screen must stay on for the 5 min
        else:
            if paused:
                dev.adb('shell', 'input keyevent KEYCODE_HOME')  # app in background
                time.sleep(1)
            dev.adb('shell', 'input keyevent KEYCODE_SLEEP')  # raw adb: the app is no longer in front

    try:
        saved = save_state(dev)
        if args.apk:
            apk = os.path.abspath(args.apk)
        else:
            apk = build()
        lib = os.path.join(ROOT, 'build/perf_library')
        if not args.no_push and not os.path.isdir(lib):
            subprocess.run([sys.executable, os.path.join(ROOT, 'scripts/perf_library.py')], cwd=ROOT, check=True)
        print(dev.adb('install', '-r', apk).strip().splitlines()[-1])
        dev.sh(f'pm grant {PKG} android.permission.POST_NOTIFICATIONS', check=False)
        with open(apk, 'rb') as f:
            sha = hashlib.file_digest(f, 'sha256').hexdigest()[:16]
        data['env'] = {'enrichment': 'off' if args.no_enrich else 'on', 'model': dev.sh('getprop ro.product.model').strip(), 'apk': sha,
                       'android': dev.sh('getprop ro.build.version.incremental').strip()}
        dev.sh('media volume --stream 3 --set 0', check=False)
        dev.sh('settings put global stay_on_while_plugged_in 0')
        dev.sh('dumpsys battery unplug')
        unplugged = True
        dev.sh('input keyevent KEYCODE_WAKEUP')
        if not args.no_push:
            assert PKG.endswith('.perf'), 'only the perf app may be cleared'
            dev.sh(f'pm clear {PKG}')
            dev.sh(f'pm grant {PKG} android.permission.READ_EXTERNAL_STORAGE', check=False)
            dev.sh(f'mkdir -p {REMOTE}/Music')
            dev.adb('push', lib + '/.', f'{REMOTE}/Music/')
            dev.sh(f'chmod -R o+rX {REMOTE}/Music')
            dev.sh(f'am start -W -n {ACTIVITY}')
            scan = wait_for(dev, 'scan', 900)
            wait_for(dev, 'heavyColumns', 300)
            print(f'scan: {scan["tracks"]} tracks in {scan["ms"] / 1000:.1f} s')
        data['env']['music files'] = dev.sh(f'find {REMOTE}/Music -type f | wc -l').strip()
        # S0 warm-up, discarded: S1's shape with a 2 min duration.
        SCENARIOS['S0'] = (WARMUP_MIN, 1, True, False, True, False)
        try:
            measure(dev, 'S0', args.scale, wake, setup=setup)
        except Exception as e:  # the warm-up is discarded, but say why it failed
            data['warmup_error'] = str(e)
            print(f'warm-up failed (discarded): {e}', file=sys.stderr)
        for name in names:
            for i in range(SCENARIOS[name][1]):
                b = dev.sh('dumpsys battery', check=False)
                run = {'scenario': name, 'run': i + 1, 'battery_start': re.findall(r'(level|temperature): (\d+)', b)}
                try:
                    run.update(measure(dev, name, args.scale, wake, setup=setup))
                except Exception as e:  # recorded; the next run goes on
                    run['error'] = f'{type(e).__name__}: {e}'
                    print(f'{name} run {i + 1} failed: {run["error"]}', file=sys.stderr)
                data['runs'].append(run)
                write_outputs(data, outdir)
                print(f'{name} run {i + 1}: ' + (run.get('error') or f'cpu {run["cpu_pct"]} %'))
    except BaseException as e:  # restore below, then report
        data['fatal'] = f'{type(e).__name__}: {e}'
        print(f'error: {data["fatal"]}', file=sys.stderr)
        raise
    finally:
        if saved is not None or unplugged:
            errs = restore_state(dev, saved, unplugged)
            data['restore_errors'] = errs
            for m in errs:
                print(f'restore failed: {m}', file=sys.stderr)
            if errs:
                print(f'by hand: adb -s {args.device} shell dumpsys battery reset; settings to put back: {saved}', file=sys.stderr)
        if data['runs'] or data.get('fatal'):
            print('written', write_outputs(data, outdir) + '.md')


if __name__ == '__main__':
    main()

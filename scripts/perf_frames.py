"""Frame statistics of scripts/perf_device.py."""
import math

FRAME_60HZ = 1000 / 60


def pct(values, p):
    """Nearest-rank percentile, as summarizeFrames in lib/core/frame_stats.dart."""
    if not values:
        return 0.0
    v = sorted(values)
    rank = max(1, min(len(v), math.ceil(p / 100 * len(v))))
    return v[rank - 1]


def summary(bursts):
    raw = [f for b in bursts for f in b.get('raw', [])]
    if not raw:
        return None
    build_ms, raster_ms = [f[0] for f in raw], [f[1] for f in raw]
    budget = min((b.get('budgetMs', FRAME_60HZ) for b in bursts), default=FRAME_60HZ)
    late = lambda limit: sum(1 for b, r in raw if b > limit or r > limit) / len(raw) * 100
    return {
        'frames': len(raw),
        'build': [pct(build_ms, p) for p in (50, 90, 99)],
        'raster': [pct(raster_ms, p) for p in (50, 90, 99)],
        'jank60': late(FRAME_60HZ),
        'jankBudget': late(budget),
        'budget': budget,
    }

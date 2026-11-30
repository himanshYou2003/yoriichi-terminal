"""Local Slayer Rank progression tracker stored in ~/.cache/yoriichi/stats.json."""

from __future__ import annotations

import json
from pathlib import Path

STATS_FILE = Path.home() / ".cache" / "yoriichi" / "stats.json"

RANKS = [
    (0, "Mizunoto (癸)"),
    (50, "Kanoto (己)"),
    (150, "Kinoe (甲)"),
    (350, "Tsuguko (継子)"),
    (700, "Hashira (柱)"),
    (1400, "Sun Origin (日ノ始祖)"),
]


def load_stats() -> dict[str, int]:
    default = {"xp": 0, "strikes": 0, "focus_mins": 0, "clean_cmds": 0}
    try:
        if STATS_FILE.is_file():
            data = json.loads(STATS_FILE.read_text(encoding="utf-8"))
            if isinstance(data, dict):
                for k in default:
                    val = data.get(k, 0)
                    if isinstance(val, int) and val >= 0:
                        default[k] = val
    except (OSError, json.JSONDecodeError):
        pass
    return default


def save_stats(stats: dict[str, int]) -> None:
    try:
        STATS_FILE.parent.mkdir(parents=True, exist_ok=True)
        tmp = STATS_FILE.with_suffix(".tmp")
        tmp.write_text(json.dumps(stats), encoding="utf-8")
        tmp.replace(STATS_FILE)
    except OSError:
        pass


def record_event(xp: int = 0, strikes: int = 0, focus_mins: int = 0, clean_cmds: int = 0) -> dict[str, int]:
    stats = load_stats()
    stats["xp"] += max(0, xp)
    stats["strikes"] += max(0, strikes)
    stats["focus_mins"] += max(0, focus_mins)
    stats["clean_cmds"] += max(0, clean_cmds)
    save_stats(stats)
    return stats


def rank_for_xp(xp: int) -> tuple[str, int | None]:
    current = RANKS[0][1]
    next_xp: int | None = None
    for threshold, name in RANKS:
        if xp >= threshold:
            current = name
        elif next_xp is None:
            next_xp = threshold
    return current, next_xp

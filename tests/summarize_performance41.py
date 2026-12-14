"""Summarize Fort benchmark samples, with one row per run and camera window."""

import argparse
import csv
import math
import statistics
from collections import defaultdict
from pathlib import Path


def summarize(folder):
    windows = defaultdict(list)
    with (folder / "Samples.csv").open(newline="", encoding="utf-8-sig") as stream:
        for frame in csv.DictReader(stream):
            windows[frame["view"]].append(frame)
    if not windows:
        raise ValueError(f"No frame samples in {folder}. For tiers see Expansion_costs.csv.")
    for view, frames in windows.items():
        if any(int(row["frame"]) != index for index, row in enumerate(frames)):
            raise ValueError(f"Discontinuous frame sequence in {folder}/{view}")
        ms = sorted(float(row["frame_ms"]) for row in frames)
        n = len(ms)
        seconds = sum(ms) / 1000
        result = dict(
            run=folder.name,
            view=view,
            frames=n,
            seconds=round(seconds, 3),
            fps=round(n / seconds, 2),
            median_ms=round(statistics.median(ms), 3),
            p95_ms=ms[math.ceil(n * 0.95) - 1],
            p99_ms=ms[math.ceil(n * 0.99) - 1],
            worst_ms=ms[-1],
            over_16_67=sum(t > 1000 / 60 for t in ms),
            over_33_33=sum(t > 1000 / 30 for t in ms),
            min_raid="",
            max_raid="",
        )
        if "raiders" in frames[0]:
            counts = [int(row["raiders"]) for row in frames]
            result.update(min_raid=min(counts), max_raid=max(counts))
        for field in ("scene_ms", "animate_ms", "host_ms", "enemies_ms", "upkeep_ms",
                      "snapshot_ms", "render_cpu_ms", "render_gpu_ms", "draw_calls"):
            mean = ""
            if field in frames[0]:
                mean = round(statistics.mean(float(row[field]) for row in frames), 3)
            result[field + "_mean"] = mean
        yield result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folders", nargs="+", type=Path, help="Run folders with Samples.csv")
    parser.add_argument("-o", "--output", required=True, type=Path)
    args = parser.parse_args()
    rows = [row for folder in args.folders for row in summarize(folder)]
    if any(args.output.resolve() == (folder / "Samples.csv").resolve() for folder in args.folders):
        parser.error("Use a separate output file to preserve the raw samples.")
    with args.output.open("w", newline="", encoding="utf-8") as stream:
        writer = csv.DictWriter(stream, fieldnames=rows[0], lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)
    print(f"{sum(row['frames'] for row in rows):,} frames in {len(rows)} windows")


if __name__ == "__main__":
    main()

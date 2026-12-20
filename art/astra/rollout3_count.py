"""Build every seed in isolation from other renderer uploads in the same process."""
import csv
import subprocess
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

here = Path(__file__).resolve().parent
cache = here / ".rollout3"
cache.mkdir(exist_ok=True)
godot = Path.home() / "Desktop/godot/Godot_v4.7.2-stable_win64_console.exe"

def check(first):
    log = cache / f"check{first}.log"
    with log.open("wb") as file:
        subprocess.run([godot, "--headless", "--path", here.parents[1] / "godot",
                        "-s", here / "rollout3_check.gd", "--", str(first), str(first+499)],
                       stdout=file, stderr=subprocess.STDOUT, check=True,
                       creationflags=subprocess.CREATE_NO_WINDOW)
    data = log.read_text(encoding="utf-8")
    assert "ERROR:" not in data, log
    return [line[5:].split(",") for line in data.splitlines() if line.startswith("WAVE ")]

with ThreadPoolExecutor(4) as pool:
    rows = [row for part in pool.map(check, range(1,2001,500)) for row in part]
assert [int(r[0]) for r in rows] == list(range(1,2001))

counts = Counter(key for row in rows for key in row[5].split())
assert 100 <= counts["atypical"] <= 160
with (here / "rollout3_amethyst2.csv").open("w", newline="", encoding="utf-8") as file:
    report = csv.writer(file, lineterminator="\n")
    report.writerow(["seed","composition","rock_share","irid_area","phantom","genes","cathedral","host","dendrite","tufts","roots","detached","triangles","intersections","valid"])
    report.writerows(rows)
assert all(row[-1] == "true" for row in rows)
assert 0 < counts["crescent"] <= 200
print(counts)
print(Counter(r[4] for r in rows if r[4]))

"""python rollout3_count.py fluorite|garnet"""
from pathlib import Path
import concurrent.futures, subprocess, sys
import csv

name = sys.argv[1]
here = Path(__file__).resolve().parent
out = here / "work" / "rollout3" / name
out.mkdir(parents=True,exist_ok=True)
godot = Path.home() / "Desktop/godot/Godot_v4.7.2-stable_win64_console.exe"

def run(first):
    part = out / f"part{first}.csv"
    log = part.with_suffix(".log")
    with log.open("wb") as stream:
        subprocess.run([godot, "--headless", "--path", here.parents[1]/"godot",
                        "-s", here/"rollout3_check.gd", "--", str(first), str(first+499), part, name],
                       stdout=stream, stderr=subprocess.STDOUT, creationflags=subprocess.CREATE_NO_WINDOW | subprocess.BELOW_NORMAL_PRIORITY_CLASS,check=True)
    if "ERROR" in log.read_text(encoding="utf-8",errors="replace"):
        raise ValueError(log)
    return list(csv.DictReader(part.open(encoding="utf-8")))

with concurrent.futures.ThreadPoolExecutor(4) as pool:
    rows = sum(pool.map(run,range(1,2001,500)),[])
assert [int(r["seed"]) for r in rows] == list(range(1,2001))
with (here/f"rollout3_{name}.csv").open("w",encoding="utf-8",newline="") as stream:
    writer = csv.DictWriter(stream,fieldnames=rows[0].keys(),lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)

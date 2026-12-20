"""python catchup_count.py fluorite|garnet"""
from pathlib import Path
import concurrent.futures, subprocess, sys
import csv

name = sys.argv[1]
here = Path(__file__).resolve().parent
out = here / "work" / name
out.mkdir(parents=True,exist_ok=True)
godot = Path.home() / "Desktop/godot/Godot_v4.7.2-stable_win64_console.exe"

def run(first):
    part = out / f"part{first}.csv"
    log = part.with_suffix(".log")
    with log.open("wb") as stream:
        subprocess.run([godot, "--headless", "--path", here.parents[1]/"godot",
                        "-s", here/"catchup_census.gd", "--", str(first), str(first+499), part, name],
                       stdout=stream, stderr=subprocess.STDOUT, creationflags=subprocess.CREATE_NO_WINDOW,check=True)
    if "ERROR" in log.read_text(encoding="utf-8",errors="replace"):
        raise ValueError(log)
    return list(csv.reader(part.open(encoding="utf-8")))

with concurrent.futures.ThreadPoolExecutor(4) as pool:
    rows = sum(pool.map(run,range(1,2001,500)),[])
assert [int(r[0]) for r in rows] == list(range(1,2001))
with (here/f"catchup_{name}.csv").open("w",encoding="utf-8",newline="") as stream:
    writer = csv.writer(stream,lineterminator="\n")
    writer.writerow("seed rock genes composition phantom_style pocket irid_area".split())
    writer.writerows(rows)

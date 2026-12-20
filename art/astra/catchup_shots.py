"""Capture ordinary game cards. Pass a seed number or life followed by its number."""
import subprocess
import sys
import time
from pathlib import Path

here = Path(__file__).resolve().parent
species = sys.argv[1]
out = here / "work" / species
out.mkdir(parents=True,exist_ok=True)
godot = Path.home() / "Desktop/godot/Godot_v4.7.2-stable_win64_console.exe"

def shoot(key, more):
    sd = key.removeprefix("life")
    start = time.monotonic()
    args = [godot, "--path", here.parents[1] / "godot", "--resolution", "390x844",
            "--fixed-fps", "12", "--disable-vsync", "-s", here / "catchup_card.gd",
            "--", f"save=astra_{species}_catchup{key}", "quiet", "area=0", f"reveal={sd}", f"astra={species}",
            f"shot=user://{species}_catchup{key}.png", "after=3600", "more="+",".join(more), f"dest={out}/{key}.png"]
    if sd!=key:
        args.append("astra_life=moss,fern,flowers,fungi,lichen,flies")
    with (out / f"{key}.log").open("wb") as stream:
        code = subprocess.call(args, stdout=stream, stderr=subprocess.STDOUT, creationflags=subprocess.CREATE_NO_WINDOW,timeout=1200)
    print(key,code,round(time.monotonic()-start,2),flush=True)
    if code:
        raise SystemExit(code)
    log = (out / f"{key}.log").read_text(encoding="utf-8", errors="replace")
    if sd!=key and log.count("OURLIFE seed ") != len(more)+1:
        raise RuntimeError(f"Missing life layer in {key}.log")
    if "SHADER ERROR" in log or "SCRIPT ERROR" in log or log.count("CAPTURE ")!=len(more)+1:
        raise RuntimeError(f"Check {key}.log")

for life in (False, True):
    keys = [k for k in sys.argv[2:] if k.startswith("life") == life]
    if keys:
        shoot(keys[0], keys[1:])

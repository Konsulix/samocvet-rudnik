"""Capture ordinary game cards. Pass a seed number or life followed by its number."""
import subprocess
import sys
import time
from pathlib import Path

here = Path(__file__).resolve().parent
out = here / "_calcite/rollout"
out.mkdir(exist_ok=True)
godot = Path.home() / "Desktop/godot/Godot_v4.7.2-stable_win64_console.exe"

def shoot(key, more):
    sd = key.removeprefix("life")
    start = time.monotonic()
    args = [godot, "--path", here.parents[1] / "godot", "--resolution", "390x844",
            "--fixed-fps", "12", "--disable-vsync", "-s", here / "calcite_rollout_card.gd",
            "--", f"save=astra_calcite_roll{key}", "quiet", "area=0", f"reveal={sd}", "astra=calcite",
            f"shot=user://calcite_roll{key}.png", "after=3600", "more="+",".join(more), f"dest={out}/{key}.png"]
    if sd!=key:
        args.append("astra_life=moss,fern,flowers,fungi,lichen,flies")
    with (out / f"{key}.log").open("wb") as stream:
        code = subprocess.call(args, stdout=stream, stderr=subprocess.STDOUT, creationflags=subprocess.CREATE_NO_WINDOW,timeout=1200)
    print(key,code,round(time.monotonic()-start,2),flush=True)
    if code:
        raise SystemExit(code)
    log = (out / f"{key}.log").read_text(encoding="utf-8", errors="replace")
    if "SCRIPT ERROR" in log or log.count("CAPTURE ")!=len(more)+1:
        raise RuntimeError(f"Check {key}.log")

shoot(sys.argv[1], sys.argv[2:])

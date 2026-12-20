"""Run the real game and capture the card after reveal. Arguments are seeds."""
import subprocess
import sys
import time
from pathlib import Path

here = Path(__file__).resolve().parent
godot = Path.home() / "Desktop/godot/Godot_v4.7.2-stable_win64_console.exe"
for sd in sys.argv[1:]:
    start = time.monotonic()
    args = [godot, "--path", here.parents[1] / "godot", "--resolution", "390x844",
            "--fixed-fps", "12", "--disable-vsync", "-s", here / "wave2_card.gd",
            "--", f"save=astra_wave{sd}", "quiet", "area=0", f"reveal={sd}", "astra=quartz",
            f"shot=user://wave{sd}.png", "after=90", f"dest={here}/w2_{sd}.png"]
    with (here / f"w2shot{sd}.log").open("wb") as out, (here / f"w2shot{sd}.err").open("wb") as err:
        code = subprocess.call(args, stdout=out, stderr=err, creationflags=subprocess.CREATE_NO_WINDOW)
    print(sd, code, round(time.monotonic()-start, 2), flush=True)

"""Run the game for each requested seed. Default to the entire rollout sheet."""
import subprocess
import sys
import time
from pathlib import Path

here = Path(__file__).resolve().parent
godot = Path.home() / "Desktop/godot/Godot_v4.7.2-stable_win64_console.exe"
(here / ".rollout").mkdir(exist_ok=True)
seeds = "842 1190 320 727 55 423 20 851 512 90 40 260 173 48 25 105 8 60 45 623 54 81 1246 69 3 47 61 64 L12 L25"
for sd in sys.argv[1:] or seeds.split():
    live = sd.startswith("L")
    label = sd
    sd = sd.lstrip("L")
    start = time.monotonic()
    args = [godot, "--path", here.parents[1] / "godot", "--resolution", "390x844",
            "--fixed-fps", "12", "--disable-vsync", "-s", here / "rollout_card.gd",
            "--", f"save=astra_ame_roll{sd}", "quiet", "area=0", f"reveal={sd}", "astra=amethyst2",
            f"shot=user://wave{sd}.png", "after=900", f"dest={here}/.rollout/{label}.png"]
    if live: args.append("astra_life=moss,fern,flowers,fungi,lichen,flies")
    with (here / f".rollout/shot{label}.log").open("wb") as out, (here / f".rollout/shot{label}.err").open("wb") as err:
        code = subprocess.call(args, stdout=out, stderr=err, creationflags=subprocess.CREATE_NO_WINDOW)
    print(sd, code, round(time.monotonic()-start, 2), flush=True)

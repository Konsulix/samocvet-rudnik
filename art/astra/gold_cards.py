"""Run the real game and capture the card after reveal. Arguments are seeds."""
import subprocess
import sys
import time
from pathlib import Path

here = Path(__file__).resolve().parent
godot = Path.home() / "Desktop/godot/Godot_v4.7.2-stable_win64_console.exe"
dest = here / "_gold" / "rollout"
dest.mkdir(parents=True,exist_ok=True)
for name in sys.argv[1:]:
    sd = name.rstrip("L")
    start = time.monotonic()
    args = [godot, "--path", here.parents[1] / "godot", "--resolution", "390x844",
            "--fixed-fps", "12", "--disable-vsync", "-s", here / "gold_card.gd",
            "--", f"save=astra_goldtest{sd}", "quiet", "area=0", f"reveal={sd}", "astra=gold",
            f"shot=user://wave{sd}.png", "after=400", f"dest={dest}/card{name}.png"]
    if name.endswith("L"):
        args.append("astra_life=moss,fern,flowers,fungi,lichen,flies")
    with (dest / f"card{name}.log").open("wb") as out, (dest / f"card{name}.err").open("wb") as err:
        code = subprocess.call(args, stdout=out, stderr=err, creationflags=subprocess.CREATE_NO_WINDOW)
    print(sd, code, round(time.monotonic()-start, 2), flush=True)

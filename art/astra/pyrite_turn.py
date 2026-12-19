"""Record six real Astra studio turns. Requires Godot, PyAV, numpy and Pillow.

Run from the root with six space-separated seeds in the desired panel order.
The studio renders each pose of the moving models in three dimensions. At
the end of the outward turn the same poses play back in reverse to loop.
"""
from argparse import ArgumentParser
from math import cos, pi
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

import av
import numpy as np
from PIL import Image


HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1] / "godot"
GODOT = Path.home() / "Desktop/godot/Godot_v4.7.2-stable_win64_console.exe"
FPS = 30


def capture(folder, seeds, side, poses):
    args = [str(GODOT), "--path", str(PROJECT), "--resolution", "320x260",
            "--script", str(HERE / "studio.gd"), "--", "pyrite", ",".join(seeds),
            str(folder / "@_%.png"), str(side), ",".join(poses), "12", "0.936", "portrait"]
    result = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, check=True)
    logs = result.stdout.decode("utf8", errors="replace")
    if "SHADER ERROR" in logs or "SCRIPT ERROR" in logs:
        raise RuntimeError(logs[-3000:])
    expected = len(seeds) * len(poses)
    made = len(list(folder.glob("*.png")))
    if made != expected:
        raise ValueError(f"{made} of {expected} views saved")
    print("GODOT", made, "views", seeds, flush=True)


def encode(folder, target, seeds, side, poses):
    frames = poses + poses[-2:0:-1]
    with av.open(str(target), "w", options={"movflags": "+faststart"}) as container:
        stream = container.add_stream("libx264", rate=FPS)
        stream.width = side*3
        stream.height = side*2
        stream.pix_fmt = "yuv420p"
        stream.options = {"crf": "20", "preset": "medium", "threads": "3"}
        frame = np.empty((2*side, 3*side, 3), dtype=np.uint8)
        for i, pose in enumerate(frames):
            for j, seed in enumerate(seeds):
                row, col = divmod(j, 3)
                with Image.open(folder / f"{seed}_{pose}.png") as view:
                    frame[row*side:(row+1)*side, col*side:(col+1)*side] = np.asarray(view)[:, :, :3]
            picture = av.VideoFrame.from_ndarray(frame, format="rgb24")
            picture.pts = i
            container.mux(stream.encode(picture))
        container.mux(stream.encode())
    with av.open(str(target)) as movie:
        count = sum(1 for _ in movie.decode(video=0))
        if count != len(frames):
            raise ValueError(f"Only {count} of {len(frames)} frames decoded")
        print("MOVIE", target.name, side*3, side*2, count, "frames", movie.duration / av.time_base,
              "seconds", target.stat().st_size, "bytes", flush=True)


def main():
    parser = ArgumentParser()
    parser.add_argument("seeds", nargs=6, type=int)
    parser.add_argument("--proof", action="store_true", help="Render a small test in pyrite_work")
    args = parser.parse_args()
    side, half = (320, 15) if args.proof else (512, 120)
    output = HERE / ("pyrite_work/proof.mp4" if args.proof else "turn_pyrite.mp4")
    output.parent.mkdir(exist_ok=True)
    seeds = [str(i) for i in args.seeds]
    poses = [f"{-39*cos(pi*k/half):.4f}" for k in range(half+1)]
    with TemporaryDirectory(prefix="pyrite_frames_", dir=HERE) as name:
        capture(Path(name), seeds, side, poses)
        encode(Path(name), output, seeds, side, poses)


if __name__ == "__main__":
    main()

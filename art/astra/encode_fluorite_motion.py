"""Mux the four unretouched RGB8 takes from fluorite_motion.gd using PyAV.

python art/astra/encode_fluorite_motion.py <source_prefix> 512 <output.mp4> 258 124 210 613
"""
import sys
from contextlib import ExitStack
from pathlib import Path

import av
import numpy as np


def main():
    prefix, size, output, *seeds = sys.argv[1:]
    width = int(size)
    frames = 240
    pixels = width * width * 3
    if len(seeds) != 4:
        raise ValueError("Supply four seeds in reading order")
    with ExitStack() as stack:
        sources = []
        for seed in seeds:
            path = Path(f"{prefix}_{seed}.rgb")
            if path.stat().st_size != frames * pixels:
                raise ValueError(f"Incomplete take for {seed}")
            sources.append(stack.enter_context(path.open("rb")))
        container = stack.enter_context(av.open(output, mode="w", options={"movflags": "+faststart"}))
        video = container.add_stream("libx264", rate=30)
        video.width = video.height = width * 2
        video.pix_fmt = "yuv420p"
        video.options = {"crf": "20", "preset": "slow", "threads": "4"}
        panel = np.empty((2 * width, 2 * width, 3), np.uint8)
        for i in range(frames):
            for loc, source in enumerate(sources):
                y, x = divmod(loc, 2)
                frame = np.frombuffer(source.read(pixels), np.uint8).reshape((width, width, 3))
                panel[y * width:(y + 1) * width, x * width:(x + 1) * width] = frame
            picture = av.VideoFrame.from_ndarray(panel, format="rgb24")
            picture.pts = i
            container.mux(video.encode(picture))
        container.mux(video.encode())
    with av.open(output) as container:
        frames_out = sum(1 for _ in container.decode(video=0))
        if frames_out != frames:
            raise ValueError(f"Expected {frames} frames, decoded {frames_out}")
        print("MOVIE", width * 2, frames_out, "frames", container.duration / av.time_base, "seconds",
              Path(output).stat().st_size, "bytes")


if __name__ == "__main__":
    main()

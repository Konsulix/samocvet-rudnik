"""Join six RGB8 takes, then decode the entire result as a check.

python art/astra/quartz_turn.py <directory> <size> <output.mp4> <csv seeds> [frames]
Use the same arguments as quartz_turn.gd. Reading order is left to right, then down.
"""
import sys
from contextlib import ExitStack
from pathlib import Path

import av
import numpy as np


def main():
    directory, size, output, selection, *length = sys.argv[1:]
    width = int(size)
    frames = int(length[0]) if length else 240
    seeds = selection.split(",")
    if len(seeds) != 6 or width % 2:
        raise ValueError("Supply six seeds and an even tile size")
    pixels = width * width * 3
    with ExitStack() as stack:
        sources = []
        for seed in seeds:
            path = Path(directory) / (seed + ".rgb")
            if path.stat().st_size != frames * pixels:
                raise ValueError(f"Incomplete take for {seed}")
            sources.append(stack.enter_context(path.open("rb")))
        container = stack.enter_context(av.open(output, mode="w", options={"movflags": "+faststart"}))
        video = container.add_stream("libx264", rate=30)
        video.width = 3 * width
        video.height = 2 * width
        video.pix_fmt = "yuv420p"
        video.options = {"crf": "19", "preset": "medium", "threads": "4"}
        panel = np.empty((video.height, video.width, 3), np.uint8)
        # The rig and its backdrop are static. A changing border means
        # part of a moving specimen has strayed beyond the safe frame.
        edges = []
        m = max(1, width // 32)
        for i in range(frames):
            for loc, source in enumerate(sources):
                y, x = divmod(loc, 3)
                frame = np.frombuffer(source.read(pixels), np.uint8).reshape((width, width, 3))
                border = (frame[:m], frame[-m:], frame[:, :m], frame[:, -m:])
                if i == 0:
                    edges.append(tuple(part.copy() for part in border))
                elif not all(np.array_equal(a, b) for a, b in zip(edges[loc], border)):
                    raise ValueError(f"{seeds[loc]} touches the margin on frame {i}")
                panel[y * width:(y + 1) * width, x * width:(x + 1) * width] = frame
            picture = av.VideoFrame.from_ndarray(panel, format="rgb24")
            picture.pts = i
            container.mux(video.encode(picture))
        container.mux(video.encode())
    with av.open(output) as container:
        timestamps = [frame.time for frame in container.decode(video=0)]
        frames_out = len(timestamps)
        if not np.allclose(np.diff(timestamps), 1 / 30):
            raise ValueError("Uneven frame spacing")
        if frames_out != frames:
            raise ValueError(f"Expected {frames} frames, decoded {frames_out}")
        print("MOVIE", width * 3, width * 2, frames_out, "frames", container.duration / av.time_base,
              "seconds", Path(output).stat().st_size, "bytes")


if __name__ == "__main__":
    main()

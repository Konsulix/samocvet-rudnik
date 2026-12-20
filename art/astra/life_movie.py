"""Join the two unmodified RGB takes, verify framing and decode all frames."""
from pathlib import Path
import sys
import av
import numpy as np


def main():
    directory = Path(sys.argv[1])
    output = Path(__file__).with_name("life_bridge_quartz.mp4")
    size, frames = 864, 300
    takes = []
    for seed in [8, 15]:
        source = directory / f"{seed}.rgb"
        assert source.stat().st_size == frames * size**2 * 3
        take = np.memmap(source, mode="r", dtype=np.uint8, shape=(frames, size, size, 3))
        for edge in [take[:, :12], take[:, -12:], take[:, :, :12], take[:, :, -12:]]:
            if (edge != edge[0]).any():
                raise ValueError(f"{seed} touches the margin")
        takes.append(take)
    with av.open(str(output), "w", options={"movflags": "+faststart"}) as out:
        video = out.add_stream("libx264", rate=30)
        video.width, video.height = size * 2, size
        video.pix_fmt = "yuv420p"
        video.options = {"crf": "17", "threads": "4", "preset": "medium"}
        for frame in range(frames):
            rgb = np.concatenate([t[frame] for t in takes], axis=1)
            picture = av.VideoFrame.from_ndarray(rgb, format="rgb24")
            picture.pts = frame
            out.mux(video.encode(picture))
        out.mux(video.encode())
    with av.open(str(output)) as src:
        times = [frame.time for frame in src.decode(video=0)]
        assert len(times) == frames and np.allclose(times, np.arange(frames) / 30)
        print("MOVIE", size * 2, size, len(times), "frames", src.duration / av.time_base, "seconds")


if __name__ == "__main__":
    main()

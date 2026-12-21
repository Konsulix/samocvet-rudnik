"""Run sway_shots.gd with 'movie' for astra8 and trilobite12, then pass the output folder here."""
from pathlib import Path
import sys

import av
import numpy as np
from PIL import Image, ImageDraw, ImageFont

directory = Path(sys.argv[1])
output = Path(__file__).with_name("sway.mp4")
font = ImageFont.truetype("segoeui.ttf", 23)
bold = ImageFont.truetype("segoeuib.ttf", 25)
mint = "#97efd1"
white = "#e8eef5"
slate = "#a3b2c5"
ink = "#0e141d"


def take(tag):
    data = np.memmap(directory / (tag + ".rgb"), dtype=np.uint8, mode="r")
    data = data.reshape(132, 2, 640, 640, 3)
    for i in [*range(10), 131]:
        assert np.array_equal(*data[i]), (tag, i)
    for i in (13, 43, 57):
        delta = np.abs(data[i, 0].astype(int) - data[i, 1]).max(axis=2)
        assert np.count_nonzero(delta > 8) > 1000
    return data


def compose(pair, name, i, detail):
    canvas = Image.new("RGB", (1280, 768), ink)
    d = ImageDraw.Draw(canvas)
    for j, pixels in enumerate(pair):
        tile = Image.fromarray(pixels)
        if detail:
            tile = tile.crop((0, 188, 320, 508)).resize((640, 640), Image.Resampling.LANCZOS)
        canvas.paste(tile, (640 * j, 64))
        d.text((320 + j * 640, 30), ("До", "После")[j], font=bold, anchor="mm", fill=(slate, mint)[j])
    d.line((639, 0, 639, 703), fill="#26313d")
    d.text((28, 733), name, font=font, anchor="lm", fill=white)
    action = ("Дрейф" if i < 9 else "Поворот вправо" if i < 18 else "Палец остановился" if i < 38
              else "Поворот влево" if i < 48 else "Бросок" if i < 78 else "Затухание")
    d.text((1252, 733), action, font=font, anchor="rm", fill=mint)
    d.rectangle((0, 765, round(1279 * i / (47 if detail else 131)), 767), fill=mint)
    return canvas


quartz, sea = take("astra8"), take("trilobite12")
with av.open(str(output), "w", options={"movflags": "+faststart"}) as out:
    stream = out.add_stream("libx264", rate=30)
    stream.width, stream.height = 1280, 768
    stream.pix_fmt = "yuv420p"
    stream.options = {"crf": "15", "threads": "4", "preset": "medium"}
    count = 0
    for frames, caption, detail in [
        (quartz, "Кварц  № 8     /     Astra", False),
        (quartz[:48], "Папоротник и фиалки     /     2× зум, скорость 0,5×", True),
        (sea, "Трилобит  № 12     /     Водоросли", False),
    ]:
        for i, pair in enumerate(frames):
            rgb = compose(pair, caption, i, detail)
            for _ in range(2 if detail else 1):
                frame = av.VideoFrame.from_image(rgb)
                frame.pts = count
                out.mux(stream.encode(frame))
                count += 1
    out.mux(stream.encode())

with av.open(str(output)) as src:
    times = [frame.time for frame in src.decode(video=0)]
    assert count == len(times) == 360 and np.allclose(times, np.arange(count) / 30)
    print(output.name, len(times), "frames", src.duration / av.time_base, "seconds")


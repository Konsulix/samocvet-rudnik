"""Make the hand-off files from cabinet_walk.tscn captures.
python proofs.py sheet <walls> [compare] [step1|step2|step3]
python proofs.py weather <parent of rain, moon, storm>
python proofs.py film  <frames> [fps] [step1|step2|step3]
python proofs.py check <walls>
Only unmodified Godot frames go into the contact sheet and movie. The
optional reference comparisons stay alongside the temporary captures.
"""
from pathlib import Path
import math
import os
import subprocess
import sys

from PIL import Image

HERE = Path(__file__).resolve().parent
W, H = 1170, 2532
GAP = 12
BACKGROUND = "#120f0e"
# Centres in the approved wide illustrations. Garden and bench have
# dedicated portrait illustrations. Use the model for the garden outline.
REF = [
    ("1_front",670),("1_front",994),("1_front",1370),("2_back",276),
    ("3_garden_phone",0),("2_back",997),("2_back",1369),("4_bench_phone",0),
]
DESIGNS = [["stones","carpet"],["desk"],["fire"],[],["garden"],
           ["jewels"],["tapestry"],["niche_a","bench"]]


def reference(k):
    name, x = REF[k-1]
    src = Image.open(HERE/"ref"/(name+".jpg"))
    if x:
        half = round(.5*src.height*W/H)
        src = src.crop((x-half,0,x+half,src.height))
    return src.resize((W,H),Image.Resampling.LANCZOS)


def sheet(path, step, compare=False):
    out = Image.new("RGB",(4*W+3*GAP,2*H+GAP),BACKGROUND)
    for k in range(1,9):
        im = Image.open(path/f"wall_{k}.png").convert("RGB")
        if im.size != (W,H):
            raise ValueError(f"wall {k}: {im.size}")
        out.paste(im,(((k-1)%4)*(W+GAP),((k-1)//4)*(H+GAP)))
        if compare:
            proof = Image.new("RGB",(3*W+GAP*2,H),BACKGROUND)
            proof.paste(im)
            proof.paste(reference(k),(W+GAP,0))
            y = 0
            images = [HERE/"things"/(label+".jpg") for label in DESIGNS[k-1]]
            images.append(HERE/"ref"/("user_room.png" if k<=4 else "2_back.jpg"))
            for image in images:
                design = Image.open(image).convert("RGB")
                design.thumbnail((W,H//len(images)-GAP),Image.Resampling.LANCZOS)
                proof.paste(design,(2*(W+GAP),y))
                y += design.height+GAP
            proof.save(path/f"compare_{k}.jpg",quality=96,subsampling=0)
    if step:
        out.save(HERE/f"sheet{step}.png",compress_level=7)
        print(f"sheet{step}.png", out.size, flush=True)
    else:
        out.thumbnail((1820,1980),Image.Resampling.LANCZOS)
        out.save(path/"review.jpg",quality=96,subsampling=0)


def weather(path):
    """Same wall across a row. Do not edit or scale the captures."""
    out = Image.new("RGB",(3*W+2*GAP,3*H+2*GAP),BACKGROUND)
    for x,night in enumerate(("rain","moon","storm")):
        for y,k in enumerate((1,3,5)):
            with Image.open(path/night/f"wall_{k}.png") as im:
                if im.size != (W,H):
                    raise ValueError(f"{night} wall {k}: {im.size}")
                out.paste(im,(x*(W+GAP),y*(H+GAP)))
    out.save(HERE/"weather3.png",compress_level=7)
    print("weather3.png",out.size,flush=True)


def film(path, fps, step):
    import imageio_ffmpeg
    frames = sorted(path.glob("turn_*.jpg"))
    if not frames or any(p.name != f"turn_{i:04d}.jpg" for i,p in enumerate(frames)):
        raise ValueError("Missing frames")
    if len(frames) % 8:
        raise ValueError("Use a multiple of eight frames")
    for p in (frames[0], frames[-1]):
        with Image.open(p) as im:
            if im.size != (W,H):
                raise ValueError(f"{p}: {im.size}")
    movie = HERE/f"turn{step}.mp4"
    sec = len(frames)/fps
    rate = math.floor(18_750_000*8/(1000*sec))
    ffmpeg = imageio_ffmpeg.get_ffmpeg_exe()
    cmd = [ffmpeg,"-nostdin","-hide_banner","-loglevel","error","-y",
           "-framerate",str(fps),"-start_number","0","-i",str(path/"turn_%04d.jpg"),
           "-vf","scale=780:1688:flags=lanczos+accurate_rnd:out_color_matrix=bt709:out_range=tv",
           "-an","-c:v","libx264","-pix_fmt","yuv420p","-colorspace","bt709",
           "-color_primaries","bt709","-color_trc","bt709","-preset","slow",
           "-b:v",f"{rate}k","-g",str(fps*4),"-threads","5",
           "-passlogfile",str(path/"rate")]
    print(len(frames),"frames",sec,"sec",rate,"kbps",flush=True)
    subprocess.run(cmd+["-pass","1","-f","null",os.devnull],check=True)
    print("First pass complete",flush=True)
    subprocess.run(cmd+["-pass","2","-movflags","+faststart",str(movie)],check=True)
    n, duration = imageio_ffmpeg.count_frames_and_secs(str(movie))
    size = movie.stat().st_size
    print(movie.name,n,"frames",duration,"sec",size,"bytes",flush=True)
    if n != len(frames) or abs(sec-duration) > .05 or size >= 20_000_000:
        raise ValueError("Check count, length or size")


if __name__ == "__main__":
    version = 3 if "step3" in sys.argv else 1 if "step1" in sys.argv else 2
    if sys.argv[1] == "sheet":
        sheet(Path(sys.argv[2]),version,"compare" in sys.argv)
    elif sys.argv[1] == "check":
        sheet(Path(sys.argv[2]),0,True)
    elif sys.argv[1] == "weather":
        weather(Path(sys.argv[2]))
    elif sys.argv[1] == "film":
        film(Path(sys.argv[2]),int(sys.argv[3]) if len(sys.argv)>3 and sys.argv[3].isdigit() else 60,version)
    else:
        raise SystemExit(__doc__)

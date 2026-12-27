"""Sound and captures for tests/cabinet_hand.tscn at --fixed-fps 60.
Use the cabinet requirements. 'drop' makes the in-game effect, 'film DIR'
packs the 900 unedited frames in DIR with that effect and rain from the game.
"""
from pathlib import Path
import os
import subprocess
import sys

import imageio_ffmpeg
import numpy as np

HERE = Path(__file__).resolve().parent
AUDIO = HERE.parents[3] / "godot/assets/audio"
DROP = AUDIO / "sfx/cab_drip.ogg"
FF = [imageio_ffmpeg.get_ffmpeg_exe(), "-hide_banner", "-loglevel", "error", "-y"]


def drip(dest=DROP):
    # The existing cave sample has a second bright tap at 200 ms. Keep
    # only the first impact, as heard through planks over a flooded shaft.
    rate = 32000
    source = AUDIO / "amb/fire/drip.ogg"
    raw = subprocess.check_output(FF + ["-i", str(source), "-af",
        "atrim=start=0.042:end=0.19,asetpts=PTS-STARTPTS,afade=t=out:st=0.124:d=0.024,"
        "asetrate=18240,aresample=32000,lowpass=f=1400", "-ac", "1", "-f", "f32le", "-"])
    impact = np.frombuffer(raw, "<f4")
    t = np.arange(rate*3//2) / rate
    rng = np.random.default_rng(9071)
    # First wall returns and a diffuse, rapidly darkening tail.
    ir = rng.normal(size=t.size) * np.exp(-5.4*t) * ((t > .026) * .026)
    ir = np.convolve(ir, np.hanning(18)/9., "same")
    for ms, strength in [(0,1.),(15,-.28),(37,.23),(69,.17),(103,-.12),(159,.09)]:
        ir[ms*32] += strength
    n = len(impact)+len(ir)-1
    wave = np.fft.irfft(np.fft.rfft(impact,n)*np.fft.rfft(ir,n), n)
    wave *= .82/np.max(np.abs(wave))
    subprocess.run(FF+["-f","f32le","-ar",str(rate),"-ac","1","-i","-",
                       "-c:a","libvorbis","-q:a","5",str(dest)],input=wave.astype("<f4").tobytes(),check=True)


def film(directory):
    directory = directory.resolve()
    frames = sorted(directory.glob("touch*.jpg"))
    if len(frames) != 900 or any(p.name != f"touch{i:03d}.jpg" for i,p in enumerate(frames)):
        raise ValueError("Expected 900 consecutive frames")
    movie = HERE / "hand1.mp4"
    # The rain is a bed for the film only. No game music or machine loop.
    # Touch frame 540 + PitWater.SOUND (1.62 s) at 60 fps.
    frames_in = FF + ["-framerate","60","-i","touch%03d.jpg"]
    sound = ["-stream_loop","-1","-i",str(AUDIO/"amb/web/rain.ogg"),"-i",str(DROP),
        "-filter_complex",
        "[1:a]lowpass=f=2200,volume=-18dB,atrim=duration=15,afade=t=in:d=0.55,afade=t=out:st=14:d=1[rain];"
        "[2:a]volume=-11dB,adelay=10633[below];[rain][below]amix=duration=first:normalize=0[sound]",
        "-map","0:v","-map","[sound]","-c:a","aac","-b:a","112k","-ar","48000"]
    video = ["-vf","scale=out_color_matrix=bt709:out_range=tv,format=yuv420p,"
             "setparams=color_primaries=bt709:color_trc=bt709:colorspace=bt709",
             "-c:v","libx264","-preset","slow","-threads","5","-g","180",
             "-b:v","9800k","-passlogfile","hand1_pass"]
    subprocess.run(frames_in+video+["-pass","1","-an","-f","null",os.devnull],cwd=directory,check=True)
    print("First pass complete", flush=True)
    subprocess.run(frames_in+sound+video+["-pass","2","-movflags","+faststart",str(movie)],
                   cwd=directory,check=True)
    count, seconds = imageio_ffmpeg.count_frames_and_secs(str(movie))
    print(movie.name, count, "frames", seconds, "s", movie.stat().st_size, "bytes")
    if count != 900 or abs(seconds-15.) > .01 or movie.stat().st_size >= 20000000:
        raise ValueError("Check movie")


if __name__ == "__main__":
    if sys.argv[1] == "drop":
        drip(Path(sys.argv[2]) if len(sys.argv)>2 else DROP)
    elif sys.argv[1] == "film":
        film(Path(sys.argv[2]))

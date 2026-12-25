"""The Mines sky whirled round (SkyWhirl): its sounds, cut from four recordings the user picked (Freesound, CC0; who and
where - godot/assets/audio/CREDITS.md).  py sky_sounds.py <folder with <id>*.ogg> <godot/assets/audio/sfx> <ffmpeg>
  sky_wind  a loop: the wind, as long as the sky flies
  sky_rise  what gathers before it breaks: it rises 3.5 s, then goes round from there (SkyWhirl.RISE_LOOP)
  sky_slam  the blow, as recorded, from its first instant
  sky_star  the great star's flight: loudest 1.55 s in, when it is down (SkyWhirl.FLY)
  sky_land  the same blow, lower, duller and far off"""
import glob, subprocess, sys
D, OUT, F = sys.argv[1:4]
src = lambda i: glob.glob(f"{D}/{i}*.ogg")[0]

def make(name, i, chain, gain):
    """chain: a filter graph from [0:a] to [o]"""
    out = f"{OUT}/{name}.ogg"
    subprocess.run([F, "-v", "error", "-y", "-i", src(i), "-filter_complex",
        f"{chain};[o]volume={gain}dB,alimiter=limit=0.89:level=0,aresample=44100[z]", "-map", "[z]", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "5", out], check=True)
    m = subprocess.run([F, "-hide_banner", "-i", out, "-af", "ebur128=peak=true", "-f", "null", "-"], capture_output=True, text=True, errors="ignore").stderr
    d = [l.split(",")[0].split()[-1] for l in m.splitlines() if "Duration" in l]
    print(name, *d, *[l.strip() for l in m.splitlines() if l.strip().startswith(("I:", "Peak:"))])

cut = lambda a, b: f"atrim={a}:{b},asetpts=PTS-STARTPTS"
# 10 s of it, evened (how loud it is, the speed says), its end laid over its beginning
make("sky_wind", 22331, f"[0:a]highpass=f=60,dynaudnorm=f=400:g=9:m=6,asplit[a][b];[a]{cut(4, 14)}[x];[b]{cut(3, 4)}[y];[x][y]acrossfade=d=1:c1=qsin:c2=qsin[o]", -3)
make("sky_rise", 403003, f"[0:a]asplit[a][b];[a]{cut(2, 9)},afade=t=in:d=0.4[x];[b]{cut(4.5, 5.5)}[y];[x][y]acrossfade=d=1:c1=qsin:c2=qsin[o]", 12)
make("sky_slam", 430977, "[0:a]anull[o]", 0)
make("sky_star", 329029, f"[0:a]{cut(5.0, 8.6)},afade=t=in:d=0.5,afade=t=out:st=1.75:d=1.8[o]", 3)
make("sky_land", 430977, "[0:a]asetrate=44100*0.78,aresample=44100,lowpass=f=1800,equalizer=f=450:t=q:w=0.9:g=4,aecho=0.9:0.7:140|310:0.30|0.18[o]", 2)

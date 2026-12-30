# Species one after another, each in its own worktree and branch made from astra-main when its turn comes.
#   py art/astra/proval/lane.py siderite,barite [until=23] [week=60]
import os, shutil, subprocess, sys, datetime as T
HERE = os.path.dirname(os.path.abspath(__file__)); MAIN = os.path.dirname(os.path.dirname(os.path.dirname(HERE))); ROOT = os.path.dirname(MAIN)
def note(t):
    with open(os.path.join(HERE, 'lanes_log.txt'), 'a', encoding='utf8') as h: h.write(f'{T.datetime.now():%d.%m %H:%M:%S} {t}\n')
    print(t, flush=True)
for sp in sys.argv[1].split(','):
    w = os.path.join(ROOT, f'astra-proval-{sp}')
    if not os.path.isdir(w):
        if shutil.disk_usage(ROOT).free < 9e9: note(f'less than 9 GB free: not starting {sp}'); break
        r = subprocess.run(['git', '-C', MAIN, 'worktree', 'add', '-b', f'astra-proval-{sp}', w, 'astra-main'], capture_output=True, text=True)
        if r.returncode: note(f'{sp}: {r.stderr[-300:]}'); break
    if not os.path.isdir(os.path.join(w, 'godot', '.godot')):
        shutil.copytree(os.path.join(MAIN, 'godot', '.godot'), os.path.join(w, 'godot', '.godot'))
    note(f'start {sp}, {shutil.disk_usage(ROOT).free/1e9:.0f} GB free')
    r = subprocess.run([sys.executable, os.path.join(w, 'art', 'astra', 'proval', 'run.py'), sp, 'cap=4'] + sys.argv[2:])
    note(f'end {sp} ({r.returncode})')
    if r.returncode == 2: break
note(f'lane {sys.argv[1]} over')

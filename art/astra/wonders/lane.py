# New impossible genes, species one after another:  py art/astra/wonders/lane.py ammonite,trilobite [until=22] [week=62]
import datetime as T, os, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
def note(t):
    with open(os.path.join(HERE, 'lanes_log.txt'), 'a', encoding='utf8') as h: h.write(f'{T.datetime.now():%d.%m %H:%M:%S} {t}\n')
    print(t, flush=True)
for sp in sys.argv[1].split(','):
    mine = next(m for m in ('cove', 'fire') if os.path.isdir(os.path.join(ROOT, f'astra-{m}-{sp}')))
    w = os.path.join(ROOT, f'astra-{mine}-{sp}')
    note(f'start {sp}')
    r = subprocess.run([sys.executable, os.path.join(w, 'art', 'astra', mine, 'run.py'), sp, f'task=TASK_wonders_{sp}.md', 'cap=2'] + sys.argv[2:])
    note(f'end {sp} ({r.returncode})')
    if r.returncode == 2: break
note(f'lane {sys.argv[1]} over')

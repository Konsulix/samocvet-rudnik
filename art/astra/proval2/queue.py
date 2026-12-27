# Second iteration of Proval (the owner's yes 27.12.2026). Several workers share one queue, so no species starts twice.
#   py art/astra/proval2/queue.py <worker> [after=<Fire Horizon's worker that must be over>] [until=12] [week=92]
import datetime as T, os, subprocess, sys, time
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
Q = ['rhodochrosite', 'barite', 'siderite', 'galena', 'sphalerite', 'agate', 'fern']
SRC = '29ff2d16'   # the texts the owner agreed to, branch claude/proval-mother-60866f
o = dict(a.split('=', 1) for a in sys.argv[2:])
def note(t):
    with open(os.path.join(HERE, 'queue_log.txt'), 'a', encoding='utf8') as h: h.write(f'{T.datetime.now():%d.%m %H:%M:%S} [{sys.argv[1]}] {t}\n')
    print(t, flush=True)
def git(w, *a): return subprocess.run(['git', '-C', w, *a], check=True, capture_output=True).stdout
if 'after' in o:   # the same place is freed when that worker of Fire Horizon's queue is over
    L = os.path.join(os.path.dirname(HERE), 'fire2', 'queue_log.txt'); note(f'waits for Fire Horizon, worker {o["after"]}')
    while f'[{o["after"]}] over' not in open(L, encoding='utf8').read(): time.sleep(30)
for sp in Q:
    try: os.close(os.open(os.path.join(HERE, f'taken_{sp}'), os.O_CREAT | os.O_EXCL))
    except FileExistsError: continue
    w = os.path.join(ROOT, f'astra-proval-{sp}'); rel = f'art/astra/proval/TASK_iter2_{sp}.md'
    mine = os.path.join(HERE, f'TASK2_{sp}.md')   # the fern: our own scans instead of photographs (the owner, 27.12)
    text = open(mine, 'rb').read() if os.path.isfile(mine) else git(w, 'show', f'{SRC}:art/astra/proval2/TASK2_{sp}.md')
    open(os.path.join(w, rel), 'wb').write(text); git(w, 'add', rel)
    git(w, 'commit', '-q', '-m', f'Задание Астре: вторая итерация, {sp}\n\nCo-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>', '--', rel)
    note(f'start {sp}')
    r = subprocess.run([sys.executable, os.path.join(w, 'art', 'astra', 'proval', 'run.py'), sp, f'task=TASK_iter2_{sp}.md', f'cap={2}',
        f'until={o.get("until", 12)}', f'week={o.get("week", 92)}'])
    note(f'end {sp} ({r.returncode})')
    if r.returncode == 2: break
note('over')

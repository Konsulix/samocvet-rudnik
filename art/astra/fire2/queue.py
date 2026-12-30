# Second iteration of Fire Horizon (the owner's yes 27.12.2026). Several workers share one queue, so no species starts twice.
#   py art/astra/fire2/queue.py <worker> [after=<log file that must hold " done "] [until=12] [week=92]
import datetime as T, os, subprocess, sys, time
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
Q = ['aragonite', 'olivine', 'realgar', 'hauyne', 'hematite', 'sulphur', 'fulgurite', 'obsidian']; CAP = {'obsidian': 2}
SRC = '6dc68088'   # the texts the owner agreed to, branch claude/fire-mother-24cbc8
o = dict(a.split('=', 1) for a in sys.argv[2:])
def note(t):
    with open(os.path.join(HERE, 'queue_log.txt'), 'a', encoding='utf8') as h: h.write(f'{T.datetime.now():%d.%m %H:%M:%S} [{sys.argv[1]}] {t}\n')
    print(t, flush=True)
def git(w, *a): return subprocess.run(['git', '-C', w, *a], check=True, capture_output=True).stdout
if 'after' in o:
    note(f'waits for {os.path.basename(o["after"])}')
    while ' done ' not in open(o['after'], encoding='utf8', errors='replace').read(): time.sleep(30)
for sp in Q:
    try: os.close(os.open(os.path.join(HERE, f'taken_{sp}'), os.O_CREAT | os.O_EXCL))
    except FileExistsError: continue
    w = os.path.join(ROOT, f'astra-fire-{sp}'); rel = f'art/astra/fire/TASK_iter2_{sp}.md'
    text = git(w, 'show', f'{SRC}:art/astra/fire2/TASK2_{sp}.md')
    open(os.path.join(w, rel), 'wb').write(text); git(w, 'add', rel)
    git(w, 'commit', '-q', '-m', f'Задание Астре: вторая итерация, {sp}\n\nCo-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>', '--', rel)
    note(f'start {sp}')
    r = subprocess.run([sys.executable, os.path.join(w, 'art', 'astra', 'fire', 'run.py'), sp, f'task=TASK_iter2_{sp}.md', f'cap={CAP.get(sp, 4)}',
        f'until={o.get("until", 12)}', f'week={o.get("week", 92)}'])
    note(f'end {sp} ({r.returncode})')
    if r.returncode == 2: break
note('over')

# One iteration of one species: a fresh Codex session, model gpt-6.3-astra, effort PERSISTENT, a hard cap in % of the week.
#   py art/astra/fire/run.py <species> [task=TASK_<species>.md] [cap=4.0] [until=9] [week=60]
# Runs in the species' worktree. Past the cap the session is stopped, then resumed once, briefly, only to commit and close the report.
# A usage limit is waited out till the deadline. `week`: does not start when the whole week is already past this percent.
import datetime as T, glob, json, os, re, subprocess, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import share
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))))
sp = sys.argv[1]; o = dict(a.split('=', 1) for a in sys.argv[2:])
cap = min(2.0, float(o.get('cap', 2)))  # the owner, 27.12: a second iteration takes 2% at most
task = o.get('task', f'TASK_{sp}.md'); week_cap = float(o.get('week', 60))
W = o.get('worktree') or os.path.join(ROOT, f'astra-fire-{sp}'); C = os.path.join(W, 'art', 'astra', 'fire')
_t = os.path.join(C, task); _x = open(_t, encoding='utf8').read(); open(_t, 'w', encoding='utf8', newline='\n').write(_x.replace('at most 4% of the owner', 'at most 2% of the owner'))
tag = task[5:-3]; log = os.path.join(C, f'{tag}_log.txt')
end = T.datetime.now().replace(hour=int(o.get('until', 9)), minute=0, second=0)
if end <= T.datetime.now(): end += T.timedelta(days=1)
POLL = float(o.get('poll', 45)); FAKE = o.get('fake')

def note(t):
    with open(log, 'a', encoding='utf8') as h: h.write(f'{T.datetime.now():%d.%m %H:%M:%S} {t}\n')
    print(t, flush=True)
def exe():
    if FAKE: return [sys.executable, FAKE]
    v = subprocess.run(['powershell', '-NoProfile', '-Command', '(Get-AppxPackage OpenAI.Codex).InstallLocation'], capture_output=True, text=True).stdout.strip()
    return [os.path.join(v, 'app', 'resources', 'codex.exe')]
def week():
    b = (0, 0)
    for f in sorted(glob.glob(os.path.join(share.SESS, '**', '*.jsonl'), recursive=True), key=os.path.getmtime)[-6:]:
        for l in open(f, encoding='utf8', errors='replace'):
            m = '"rate_limits"' in l and re.search(r'"primary":\{"used_percent":([\d.]+).*?"resets_at":(\d+)', l)
            if m: b = max(b, (int(m.group(2)), float(m.group(1))))
    return b[1] if b[0] > time.time() else 0.0
def spent(): return max(0, share.used(W, since) - base) / share.TOK

def go(prompt, sid, limit, effort='persistent'):
    out = os.path.join(C, f'{tag}_run_{len(glob.glob(os.path.join(C, tag + "_run_*.txt"))) + 1}.txt')
    a = exe() + ['--search', 'exec'] + (['resume', sid] if sid else []) + [prompt, '-m', 'gpt-6.3-astra', '-c', f'model_reasoning_effort={effort}',
        '--dangerously-bypass-approvals-and-sandbox', '-o', os.path.join(C, f'{tag}_last.txt')]
    why = ''
    with open(out, 'w', encoding='utf8') as h:
        p = subprocess.Popen(a, cwd=W, stdin=subprocess.DEVNULL, stdout=h, stderr=subprocess.STDOUT)
        while p.poll() is None:
            time.sleep(POLL); u = spent()
            why = 'cap' if u >= limit else 'deadline' if T.datetime.now() >= end else ''
            if why:
                note(f'{why}: {u:.2f}% used, stopping')
                subprocess.run(['taskkill', '/PID', str(p.pid), '/T', '/F'], capture_output=True); p.wait(); break
    text = open(out, encoding='utf8', errors='replace').read()
    m = re.search(r'session id:\s*([0-9a-f-]{36})', text)
    return why, sid or (m.group(1) if m else ''), text

if week() >= week_cap: note(f'week {week():.0f}% >= {week_cap:.0f}%: not starting'); sys.exit(2)
since = time.time() - 5; base = 0
json.dump(dict(worktree=W, since=since, base=base, cap=cap), open(os.path.join(C, f'budget_{sp}.json'), 'w', encoding='utf8'))
note(f'start {task}, cap {cap}%, week {week():.0f}%, deadline {end:%d.%m %H:%M}')
prompt = f'Read art/astra/fire/{task} and do exactly what it asks, on your own, then stop. Do not ask questions.'
sid = ''
for n in range(8):
    why, sid, text = go(prompt, sid, cap)
    note(f'session {sid or "none"}, {spent():.2f}% used {why}')
    if why == 'cap' and sid:
        go('Your share of the week is used up. Do not improve anything: make sure the work compiles, commit it, add a short honest summary to the '
            'Russian report, commit, stop.', sid, cap + 0.25, 'medium')
    if why: break
    m = re.search(r'try again at (?:[A-Za-z]+ \d+\w*, \d{4} )?(\d{1,2}):(\d{2})\s*(AM|PM)', text)
    if not m: break
    at = T.datetime.now().replace(hour=int(m[1]) % 12 + (12 if m[3] == 'PM' else 0), minute=int(m[2]), second=0) + T.timedelta(minutes=3)
    if at < T.datetime.now(): at += T.timedelta(days=1)
    note(f'usage limit: waiting until {at:%d.%m %H:%M}')
    if at >= end: note('it resets after the deadline'); break
    while T.datetime.now() < at: time.sleep(30)
    prompt = f'You were interrupted by the usage limit. Re-read art/astra/fire/{task} and finish what is left, then stop. Do not ask questions.'
note(f'done {sp}: {spent():.2f}% of {cap}%, week {week():.0f}%')

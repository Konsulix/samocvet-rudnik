# Minerals the owner starts himself, each in its own Codex chat. Three folders at most, used again and again: the disk is nearly full.
#   py lanes.py start <key>    a free folder on a fresh branch astra-minerals-<key> from astra-main; the same key gets its own folder back
#   py lanes.py share <key>    how much of the 4% of the week this chat and its helpers have used
#   py lanes.py finish <key>   everything is committed: the folder is free for the next mineral, the branch stays
#   py lanes.py prepare 1|2|3  makes a folder, once, by hand
import contextlib, glob, json, os, re, shutil, subprocess, sys, time
ROOT = r'C:\Users\Максим\Documents\samocvet-rudnik\.claude\worktrees'; MAIN = os.path.join(ROOT, 'astra-main')
STATE = os.path.join(ROOT, 'astra-minerals.json'); LOCK = STATE + '.lock'
SESS = os.path.expanduser('~/.codex/sessions'); CAP = 4.0
TOK = 20.2e6    # tokens in 1% of the week, measured 21-22.12 on seven persistent runs
MINE = ('godot/scripts/astra', 'godot/shaders/astra', 'godot/assets/astra', 'art/astra')

def git(where, *a, ok=False):
    r = subprocess.run(['git', '-C', where, '-c', 'core.quotepath=false', *a], capture_output=True, text=True, encoding='utf8', errors='replace')
    if r.returncode and not ok: sys.exit(f'git {" ".join(a)}: {r.stderr.strip()[-400:]}')
    return r
@contextlib.contextmanager
def held():
    for _ in range(600):
        try: os.close(os.open(LOCK, os.O_CREAT | os.O_EXCL)); break
        except FileExistsError:
            if time.time() - os.path.getmtime(LOCK) > 900: os.remove(LOCK)
            time.sleep(1)
    else: sys.exit('another chat is still making its folder: run this again in a few minutes')
    try: yield
    finally: os.remove(LOCK)
def read(): return json.load(open(STATE, encoding='utf8')) if os.path.exists(STATE) else {}
def write(s): json.dump(s, open(STATE, 'w', encoding='utf8'), indent=1)
def tokens(root):
    """the chat `root` and every helper it started, with the size each has reached"""
    n = {}
    for f in glob.glob(os.path.join(SESS, '**', '*.jsonl'), recursive=True):
        if time.time() - os.path.getmtime(f) > 14 * 86400: continue
        with open(f, encoding='utf8', errors='replace') as h:
            try: p = json.loads(h.readline()).get('payload', {})
            except ValueError: continue
            if root not in (p.get('id'), p.get('session_id'), p.get('parent_thread_id')): continue
            t = 0
            for l in h:
                if '"total_token_usage"' in l:
                    m = re.search(r'"total_token_usage":\{[^}]*"total_tokens":(\d+)', l)
                    if m: t = max(t, int(m[1]))
        n[p['id']] = t
    return sum(n.values())
def root_of(me):
    for f in glob.glob(os.path.join(SESS, '**', f'*{me}.jsonl'), recursive=True):
        with open(f, encoding='utf8', errors='replace') as h: return json.loads(h.readline())['payload'].get('session_id') or me
    return me

def start(key):
    me = root_of(os.environ.get('CODEX_THREAD_ID', '')) if os.environ.get('CODEX_THREAD_ID') else ''
    with held():
        s = read(); branch = f'astra-minerals-{key}'
        lane = next((l for l, v in s.items() if v.get('key') == key), None)
        if lane:
            v = s[lane]
            if me and me != v['chat']: v['before'] = v.get('before', 0) + (tokens(v['chat']) - v['base'] if v['chat'] else 0); v['chat'] = me; v['base'] = tokens(me)
            write(s)
        else:
            lane = next((l for l in ('1', '2', '3') if not s.get(l, {}).get('key')), None)
            if not lane: sys.exit('all three folders are busy with ' + ', '.join(v['key'] for v in s.values()) + '. Do not make a fourth: tell the owner and stop.')
            w = os.path.join(ROOT, f'astra-minerals-{lane}')
            there = git(MAIN, 'rev-parse', '-q', '--verify', f'refs/heads/{branch}', ok=True).returncode == 0
            if not os.path.isdir(os.path.join(w, 'godot', '.godot')): sys.exit(f'{w} is missing: tell the owner and stop.')
            if git(w, 'status', '--porcelain', '--untracked-files=no').stdout.strip(): sys.exit(f'{w} has uncommitted changes nobody owns: tell the owner and stop.')
            git(w, 'switch', *([branch] if there else ['--no-track', '-c', branch, 'astra-main']))
            s[lane] = dict(key=key, chat=me, base=tokens(me) if me else 0, before=0); write(s)
    print(f'Your folder: {os.path.join(ROOT, "astra-minerals-" + lane)}\nYour branch: {branch}')
    if not me: print('This chat could not be recognised, so its share cannot be counted: tell the owner.')

def share(key):
    v = next((v for v in read().values() if v.get('key') == key), None)
    if not v or not v['chat']: sys.exit('this chat is not counted: run "start" first, or tell the owner')
    p = (tokens(v['chat']) - v['base'] + v['before']) / TOK; k = p / CAP
    print(f'used {p:.2f}% of the week, your share is {CAP:.0f}%: {k*100:.0f}% of it.',
        'STOP NOW: commit what works, close the report.' if k >= 1 else 'STOP IMPROVING: finish the sheet and the report, commit, stop.' if k >= .85 else 'Go on.')

def prepare(n):
    """made once, minutes long, not by Astra: a chat's command may be cut off halfway"""
    w = os.path.join(ROOT, f'astra-minerals-{n}')
    if shutil.disk_usage(ROOT).free < 9e9: sys.exit('less than 9 GB free')
    if not os.path.exists(os.path.join(w, '.git')): git(MAIN, 'worktree', 'add', '--detach', w, 'astra-main')
    shutil.copytree(os.path.join(MAIN, 'godot', '.godot'), os.path.join(w, 'godot', '.godot'), dirs_exist_ok=True)
    print(w, 'ready')

def finish(key):
    with held():
        s = read(); lane = next((l for l, v in s.items() if v.get('key') == key), None)
        if not lane: sys.exit(f'{key} holds no folder')
        w = os.path.join(ROOT, f'astra-minerals-{lane}')
        left = git(w, 'status', '--porcelain', '--untracked-files=no').stdout + git(w, 'status', '--porcelain', '--', *MINE).stdout
        if left.strip(): sys.exit('not everything is committed yet:\n' + '\n'.join(sorted(set(left.splitlines()))))
        s[lane] = {}; write(s)
    print(f'folder {lane} is free, the work is on branch astra-minerals-{key}')

if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf8')
    if len(sys.argv) != 3 or sys.argv[1] not in ('start', 'share', 'finish', 'prepare') or not re.fullmatch(r'[a-z_]+|[123]', sys.argv[2]): sys.exit(__doc__ or 'lanes.py start|share|finish <key>')
    globals()[sys.argv[1]](sys.argv[2])

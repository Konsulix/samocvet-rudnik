# How much of its share of the weekly limit an iteration has used:  py art/astra/cabinet/share.py <species>
# Counted by tokens, because the week's own percent is whole numbers and shared by the sessions running side by side.
import json, os, re, sys, glob
TOK = 20.2e6    # tokens in 1% of the week: seven persistent runs of Copper Mountain, 545M tokens = 27% (21-22.12)
HERE = os.path.dirname(os.path.abspath(__file__))
SESS = os.environ.get('COVE_SESSIONS') or os.path.expanduser('~/.codex/sessions')

def used(worktree, since):
    """tokens of every Codex session of this worktree begun after `since` (unix time)"""
    n = 0; want = os.path.normcase(os.path.normpath(worktree))
    for f in glob.glob(os.path.join(SESS, '**', '*.jsonl'), recursive=True):
        if os.path.getmtime(f) < since: continue
        with open(f, encoding='utf8', errors='replace') as h: head = h.readline()
        try: p = json.loads(head).get('payload', {})
        except ValueError: continue
        if os.path.normcase(os.path.normpath(p.get('cwd', '?'))) != want: continue
        t = 0
        with open(f, encoding='utf8', errors='replace') as h:
            for l in h:
                if '"total_token_usage"' in l:
                    m = re.search(r'"total_token_usage":\{[^}]*"total_tokens":(\d+)', l)
                    if m: t = max(t, int(m.group(1)))
        n += t
    return n

if __name__ == '__main__':
    s = json.load(open(os.path.join(HERE, f'budget_{sys.argv[1]}.json'), encoding='utf8'))
    p = max(0, used(s['worktree'], s['since']) - s.get('base', 0)) / TOK
    k = p / s['cap']
    print(f"used {p:.2f}% of the week, your share is {s['cap']}%: {k*100:.0f}% of it.",
        'STOP IMPROVING: finish the sheets and the report, commit, stop.' if k >= .85 else 'Go on.')

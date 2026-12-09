# Draw an image through OpenRouter (when Codex has no image tool): py gen_or.py <out.png> <prompt.txt> [ref.png ...]
# Model: env OR_IMAGE_MODEL, default openai/gpt-5.4-image-2. Key: env OPENROUTER_API_KEY.
import base64, json, os, sys, urllib.request
out, prompt_f, refs = sys.argv[1], sys.argv[2], sys.argv[3:]
prompt = open(prompt_f, encoding="utf-8").read()
content = [{"type": "text", "text": prompt}]
for r in refs:
    b = base64.b64encode(open(r, "rb").read()).decode()
    content.append({"type": "image_url", "image_url": {"url": "data:image/png;base64," + b}})
body = {"model": os.environ.get("OR_IMAGE_MODEL", "openai/gpt-5.4-image-2"),
        "messages": [{"role": "user", "content": content}], "modalities": ["image", "text"]}
req = urllib.request.Request("https://openrouter.ai/api/v1/chat/completions", data=json.dumps(body).encode(),
    headers={"Authorization": "Bearer " + os.environ["OPENROUTER_API_KEY"], "Content-Type": "application/json"})
d = json.load(urllib.request.urlopen(req, timeout=600))
imgs = d["choices"][0]["message"].get("images") or []
if not imgs:
    print("NO IMAGE:", json.dumps(d)[:800]); sys.exit(1)
url = imgs[0]["image_url"]["url"]
open(out, "wb").write(base64.b64decode(url.split(",", 1)[1]))
print("saved", out)

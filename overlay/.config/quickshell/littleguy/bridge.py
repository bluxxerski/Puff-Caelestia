#!/usr/bin/env python3
"""Little Guy's private, localhost-only Ollama and state bridge."""
import json, os, sys, urllib.request, urllib.error, tempfile, pathlib
STATE=pathlib.Path(os.environ.get("XDG_STATE_HOME", str(pathlib.Path.home()/".local/state")))/"littleguy"/"state.json"
BASE="http://127.0.0.1:11434"
SYSTEM="You are Little Guy, a friendly, helpful desktop mascot. Be concise, kind, age-appropriate and honest. You cannot see the user's screen, files, or other chats. Only respond to the conversation the user sends you."
def emit(obj): print(json.dumps(obj,ensure_ascii=False),flush=True)
def req(path,payload=None,timeout=4):
    data=None if payload is None else json.dumps(payload).encode()
    return urllib.request.urlopen(urllib.request.Request(BASE+path,data=data,headers={"Content-Type":"application/json"}),timeout=timeout)
def load():
    if not STATE.exists(): return {}
    return json.loads(STATE.read_text())
def save(d):
    STATE.parent.mkdir(mode=0o700,parents=True,exist_ok=True)
    fd,tmp=tempfile.mkstemp(prefix=".state-",dir=STATE.parent)
    try:
        os.fchmod(fd,0o600)
        with os.fdopen(fd,"w") as f: json.dump(d,f,ensure_ascii=False);f.flush();os.fsync(f.fileno())
        os.replace(tmp,STATE)
    finally:
        if os.path.exists(tmp): os.unlink(tmp)
def models():
    try:
        with req("/api/tags") as r: d=json.load(r)
        return {"online":True,"models":[m.get("name") or m.get("model") for m in d.get("models",[]) if m.get("name") or m.get("model")]}
    except Exception: return {"online":False,"models":[]}
def chat(d):
    model=d.get("model")
    if not isinstance(model,str) or not model: raise ValueError("Choose an installed model first.")
    msgs=[{"role":"system","content":SYSTEM}]
    for m in d.get("messages",[])[-30:]:
        if m.get("role") in ("user","assistant") and isinstance(m.get("content"),str):
            msgs.append({"role":m["role"],"content":m["content"][:40000]})
    payload={"model":model,"messages":msgs,"stream":True,"keep_alive":"2m","options":{"num_predict":4096,"num_ctx":8192}}
    if "qwen3.5" in model.lower() or "qwen3:" in model.lower(): payload["think"]=True
    response=""
    try:
        with req("/api/chat",payload,timeout=300) as r:
            for line in r:
                if not line.strip():continue
                obj=json.loads(line)
                if obj.get("error"): raise RuntimeError(str(obj["error"]))
                m=obj.get("message",{})
                if m.get("thinking"): emit({"type":"thinking"})
                if m.get("content"):
                    response+=m["content"];emit({"type":"delta","content":m["content"]})
                if obj.get("done"):break
        if not response.strip():raise RuntimeError("The model finished its reasoning without a reply. Try a shorter question.")
        emit({"type":"done","content":response})
    except urllib.error.HTTPError as e:
        try: msg=json.loads(e.read()).get("error",str(e))
        except Exception:msg=str(e)
        emit({"type":"error","message":msg})
    except urllib.error.URLError: emit({"type":"error","message":"Can't reach Ollama. Start Ollama and install a model first."})
    except Exception as e: emit({"type":"error","message":str(e)})
def main():
    cmd=sys.argv[1]
    if cmd=="load":emit(load())
    elif cmd=="save":save(json.loads(sys.stdin.readline()));emit({"saved":True})
    elif cmd=="models":emit(models())
    elif cmd=="chat":chat(json.loads(sys.stdin.readline()))
    else:raise ValueError("Unknown command")
if __name__=="__main__":
    try:main()
    except Exception as e:emit({"type":"error","message":str(e)});sys.exit(1)


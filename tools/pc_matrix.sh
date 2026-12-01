#!/bin/bash
# Banc de tests sur le PC : enchaîne des modèles LiteRT-LM dans repro.html (Chrome piloté via CDP)
# et écrit un tableau dans logs/pc_matrix.md. Prérequis : serve.py sur 8765, Chrome avec
# --remote-debugging-port (CDP_PORT, 9333 par défaut) et un onglet ouvert sur localhost:8765.
DIR=$(cd "$(dirname "$0")/.." && pwd); cd "$DIR"
PY=${PY:-python3}; CDP=${CDP_PORT:-9333}
P="ctx=2048&out=160&prompt=Explique%20en%20quelques%20phrases%20comment%20fonctionne%20un%20processeur."
RUNS=("$@")
echo "| Modèle | Statut | Chargement | Décodage | Pic GPU | Réponse |" > logs/pc_matrix.md
echo "|---|---|---|---|---|---|" >> logs/pc_matrix.md
for r in "${RUNS[@]}"; do
  id=${r%%|*}; q=${r#*|}
  "$PY" - "$CDP" "http://localhost:8765/repro.html?$q&$P&run=1&id=$id" <<'EOF'
import json, sys, urllib.request, websocket
port, url = sys.argv[1], sys.argv[2]
tabs = json.load(urllib.request.urlopen(f"http://localhost:{port}/json"))
page = next(t for t in tabs if t["type"] == "page" and "localhost:8765" in t["url"])
ws = websocket.create_connection(page["webSocketDebuggerUrl"], timeout=30, suppress_origin=True)
ws.send(json.dumps({"id": 1, "method": "Page.navigate", "params": {"url": url}})); ws.recv()
EOF
  for i in $(seq 1 450); do
    grep -q "\"id\":\"$id\".*\"ev\":\"\(DONE\|FAIL\)\"" logs/repro.log && break; sleep 2
  done
  python3 - "$id" >> logs/pc_matrix.md <<'EOF'
import json, sys
rid = sys.argv[1]; ev = {}; peak = 0
for l in open("logs/repro.log"):
    if f'"id":"{rid}"' not in l: continue
    try: d = json.loads(l)
    except Exception: continue
    ev[d["ev"]] = d; peak = max(peak, d.get("gpuPeakMB", 0))
g = ev.get("generate.done", {}); b = g.get("bench", {})
status = "OK" if "generate.done" in ev else ("ÉCHEC" if "FAIL" in ev else "DÉLAI")
txt = (g.get("text") or g.get("thought") or ev.get("FAIL", {}).get("error", "") or "")[:90]
txt = txt.replace("|", "/").replace("\n", " ")
load = ev.get("engine.create.done", {}).get("s", "")
dec = f'{b.get("lastDecodeTokensPerSecond", 0):.0f} tok/s' if b else ""
print(f"| {rid} | {status} | {load} s | {dec} | {peak:.0f} Mo | {txt} |")
EOF
  tail -1 logs/pc_matrix.md
done

#!/bin/bash
# Banc de tests : enchaîne plusieurs modèles / backends LiteRT-LM sur le téléphone via repro.html
# (contournement Adreno actif) et produit un tableau récapitulatif dans logs/matrix.md.
DIR=$(cd "$(dirname "$0")/.." && pwd); cd "$DIR"
P="ctx=2048&out=128&fix=1&prompt=Explique%20en%20quelques%20phrases%20comment%20fonctionne%20un%20processeur."
RUNS=(
  "m-e2b-artisan|model=hf://litert-community/gemma-4-E2B-it-litert-lm&backend=GPU_ARTISAN"
  "m-e2b-gpu|model=hf://litert-community/gemma-4-E2B-it-litert-lm/gemma-4-E2B-it.litertlm&backend=GPU"
  "m-qwen-int8-gpu|model=hf://litert-community/Qwen3-0.6B/Qwen3-0.6B.litertlm&backend=GPU"
  "m-qwen-int4-gpu|model=hf://litert-community/Qwen3-0.6B/Qwen3-0.6B_dynamic_wi4b32_afp32.litertlm&backend=GPU"
  "m-qwen-int8-cpu|model=hf://litert-community/Qwen3-0.6B/Qwen3-0.6B.litertlm&backend=CPU"
  "m-e4b-artisan|model=hf://litert-community/gemma-4-E4B-it-litert-lm&backend=GPU_ARTISAN"
)
echo "| Essai | Statut | Chargement | Prefill | Décodage | Pipelines KO | RAM libre min | Réponse |" > logs/matrix.md
echo "|---|---|---|---|---|---|---|---|" >> logs/matrix.md
for r in "${RUNS[@]}"; do
  id=${r%%|*}; q=${r#*|}
  out=$(tools/phone_repro.sh "$id" "$q&$P" 900 2>&1)
  status=$(echo "$out" | grep -o "== $id : [A-Z]*" | awk '{print $4}')
  pj="logs/$id/page.jsonl"
  python3 - "$pj" "$id" "$status" "$(echo "$out" | grep -o 'mémoire libre min : [0-9]*' | grep -o '[0-9]*$')" >> logs/matrix.md <<'EOF'
import json, sys
pj, rid, status, memmin = sys.argv[1:5]
ev = {}
fails = 0
for l in open(pj):
    try: d = json.loads(l)
    except Exception: continue
    ev.setdefault(d["ev"], d)
    if d["ev"] == "pipelines": fails = d.get("failed", 0)
    if d["ev"] in ("generate.done", "FAIL", "engine.create.done"): ev[d["ev"]] = d
g = ev.get("generate.done", {}); b = g.get("bench", {})
load = ev.get("engine.create.done", {}).get("s", "")
err = ev.get("FAIL", {}).get("error", "")[:80].replace("|", "/").replace("\n", " ")
txt = (g.get("text") or g.get("thought") or err or "")[:70].replace("|", "/").replace("\n", " ")
pf = f'{b.get("lastPrefillTokensPerSecond", 0):.0f} tok/s' if b else ""
dc = f'{b.get("lastDecodeTokensPerSecond", 0):.1f} tok/s ({b.get("lastDecodeTokenCount", 0)} tok)' if b else ""
print(f"| {rid} | {status} | {load} s | {pf} | {dc} | {fails} | {memmin} Mo | {txt} |")
EOF
  tail -1 logs/matrix.md
done

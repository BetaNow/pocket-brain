#!/bin/bash
# Essais de plusieurs modèles sur le téléphone (repro.html, contournement Adreno, purge du cache après chaque essai).
DIR=$(cd "$(dirname "$0")/.." && pwd); cd "$DIR"
P="ctx=2048&out=160&fix=1&purge=1&prompt=Explique%20en%20quelques%20phrases%20comment%20fonctionne%20un%20processeur."
H="https://huggingface.co/litert-community"
echo "| Modèle | Statut | Chargement | Décodage | Pic GPU | RAM libre min | Réponse |" > logs/phone_models.md
echo "|---|---|---|---|---|---|---|" >> logs/phone_models.md
for r in "$@"; do
  id=${r%%|*}; q=${r#*|}
  out=$(tools/phone_repro.sh "$id" "$q&$P" 600 2>&1)
  st=$(echo "$out" | grep -o "== $id : .*" | sed "s/== $id : //")
  mm=$(echo "$out" | grep -o 'mémoire libre min : [0-9]*' | grep -o '[0-9]*$')
  python3 - "$id" "$st" "$mm" >> logs/phone_models.md <<'PY'
import json, sys
rid, st, mm = sys.argv[1:4]; ev = {}; peak = 0
for l in open("logs/repro.log"):
    if f'"id":"{rid}"' not in l: continue
    try: d = json.loads(l)
    except Exception: continue
    ev[d["ev"]] = d; peak = max(peak, d.get("gpuPeakMB", 0))
g = ev.get("generate.done", {}); b = g.get("bench", {})
txt = (g.get("text") or g.get("thought") or ev.get("FAIL", {}).get("error", "") or "")[:80].replace("|", "/").replace("\n", " ")
dec = f'{b.get("lastDecodeTokensPerSecond", 0):.1f} tok/s' if b else ""
print(f'| {rid} | {st} | {ev.get("engine.create.done", {}).get("s", "")} s | {dec} | {peak:.0f} Mo | {mm} Mo | {txt} |')
PY
  tail -1 logs/phone_models.md
done

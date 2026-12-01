# Pocket Brain

Un cerveau de poche : une page web qui fait tourner **Gemma 4** (E2B / E4B) — ou Qwen3 0.6B — **entièrement dans le navigateur**,
sur le GPU, l'iGPU, le CPU ou le NPU de l'appareil. Rien n'est installé, aucune donnée ne quitte l'appareil :
seuls les poids du modèle sont téléchargés une fois depuis Hugging Face puis gardés en cache.

- Moteurs : [LiteRT-LM](https://github.com/google-ai-edge/LiteRT-LM) (WebGPU, le plus rapide) et
  [transformers.js](https://github.com/huggingface/transformers.js) (WebGPU, CPU/WASM, NPU/WebNN).
- « Auto » choisit la combinaison la plus rapide (vitesses mesurées sur l'appareil, sinon estimées).
- Conversations multiples, images, compression du contexte, Material Design 3.
- Windows, macOS, Linux, Android, iOS. Sous Linux, Chrome peut demander `chrome://flags/#enable-vulkan` pour WebGPU.

## Lancer en local

```
python3 serve.py        # puis http://localhost:8000
```

`serve.py` ajoute les en-têtes d'isolation cross-origin et donne la RAM / VRAM libres à la page.
Sur un hébergement statique (GitHub Pages), `sw.js` ajoute ces en-têtes côté navigateur.

## Outils de test

- `repro.html` : banc de test LiteRT-LM instrumenté (pipelines WebGPU, mémoire GPU, erreurs).
- `shader_repro.html` : repro minimale d'un bug de compilation WebGPU sur Adreno 6xx (`f16` + `textureStore`),
  contourné dans la page par une réécriture des shaders.
- `tools/phone_repro.sh`, `tools/phone_matrix.sh` : essais reproductibles sur un téléphone Android via ADB.

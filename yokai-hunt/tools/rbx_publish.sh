#!/usr/bin/env bash
# 組み立てて公開版の場所へ送る。つかい方: ROJO=... tools/rbx_publish.sh <universe> <place>
set -euo pipefail
cd "$(dirname "$0")/../rbx"
python3 - <<'PY'
# 上げていない絵・音・模型が残ったまま公開すると、字が別の字になる。番号と中身がそろっているかを先に見る
import glob, hashlib, json, os, sys
A = '../art/rbx'; d = json.load(open('../tools/rbx_ids.json')); L = open('src/shared/Assets.luau').read()
bad = [k for k, v in d.items() if os.path.exists(f'{A}/{k}') and hashlib.sha256(open(f'{A}/{k}', 'rb').read()).hexdigest()[:16] != v['h']]
bad += [k for k, v in d.items() if '/type_' in k and str(v['id']) not in L]
bad += [os.path.basename(f) for f in glob.glob(f'{A}/ui/type_*.png') if 'ui/'+os.path.basename(f) not in d]
if bad: sys.exit('公開を中止。先に tools/rbx_upload.py: ' + ' '.join(bad[:12]))
PY
"${ROJO:-rojo}" build default.project.json -o Magagari.rbxl
curl -sS --fail-with-body -X POST -H "x-api-key: set-by-proxy" -H "Content-Type: application/octet-stream" --data-binary @Magagari.rbxl "https://apis.roblox.com/universes/v1/$1/places/$2/versions?versionType=Published"
echo

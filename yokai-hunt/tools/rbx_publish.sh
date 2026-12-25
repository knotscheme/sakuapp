#!/usr/bin/env bash
# 組み立てて公開版の場所へ送る。つかい方: ROJO=... tools/rbx_publish.sh <universe> <place>
set -euo pipefail
cd "$(dirname "$0")/../rbx"
"${ROJO:-rojo}" build default.project.json -o Magagari.rbxl
curl -sS --fail-with-body -X POST -H "x-api-key: set-by-proxy" -H "Content-Type: application/octet-stream" --data-binary @Magagari.rbxl "https://apis.roblox.com/universes/v1/$1/places/$2/versions?versionType=Published"
echo

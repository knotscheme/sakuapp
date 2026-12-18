#!/usr/bin/env bash
# 寿司を飛ばして届けろ：Rojo でビルドして Open Cloud で公開する
# つかい方: ROJO=/path/to/rojo tools/pub_sf.sh
set -euo pipefail
cd "$(dirname "$0")/../rbx"
ROJO="${ROJO:-rojo}"
UNIVERSE=10789299505
PLACE=112639047487901
"$ROJO" build default.project.json -o SushiFling.rbxl
curl -sS --fail-with-body -X POST \
  -H "x-api-key: set-by-proxy" \
  -H "Content-Type: application/octet-stream" \
  --data-binary @SushiFling.rbxl \
  "https://apis.roblox.com/universes/v1/${UNIVERSE}/places/${PLACE}/versions?versionType=Published"
echo

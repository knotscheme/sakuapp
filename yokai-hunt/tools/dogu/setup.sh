#!/bin/bash
# 新しい作業場所に道具をそろえる。使い方: S=<スクラッチの絶対パス> bash tools/dogu/setup.sh （リポジトリの yokai-hunt/ で）
# rojo・lune・selene は cargo で組み立てるので、裏で走らせること（合わせて 10〜20 分ほど）
set -e
: "${S:?S に作業場所の絶対パスを入れる}"
D=$(cd "$(dirname "$0")" && pwd); mkdir -p "$S"/{r,h,tj,fonts_dl/x}; OLD=/tmp/claude-0/s/610201669388/scratchpad
cp -r "$D"/*.py "$D"/*.sh "$D"/six6 "$D"/six7 "$S"/; rm -f "$S/setup.sh"; cp "$D"/tj/*.json "$S/tj/"
grep -rlF "$OLD" "$S" --include=*.py --include=*.sh | while read -r f; do sed -i "s#$OLD#$S#g" "$f"; done   # 古い作業場所の名を書き換える
for f in "$D"/data/*; do case $f in *.xz) xz -dkc "$f" > "$S/$(basename "${f%.xz}")";; *) cp "$f" "$S"/;; esac; done
[ "$1" = files ] && { echo "写し終わり"; exit 0; }
[ -x "$S/venv/bin/python" ] || python3 -m venv "$S/venv"
"$S/venv/bin/pip" install -q bpy==5.3.1 numpy opencv-python-headless scipy pillow scikit-image numba
(cd "$S/fonts_dl" && for p in shippori-mincho@5.3.1 yuji-syuku@5.3.2; do npm pack -s @fontsource/$p; done; for t in *.tgz; do tar xzf "$t" -C x --wildcards '*japanese-700-normal.woff' '*japanese-400-normal.woff' 2>/dev/null || true; done)
cargo install rojo --version 7.8.1 --locked --root "$S/rojo"
cargo install lune --version 0.11.2 --locked --root "$S/lune"
cargo install selene --version 0.33.0 --locked --no-default-features --features roblox --root "$S/selene"
echo "そろった"

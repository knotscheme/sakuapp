# 陽子の作り直し。一段が2分を超えないよう二つに分けてある。A を終えてから B（顔の絵は A で作り直すので、B だけを二度動かさない）
# 使い方：WORK=作業の場所 PY=python bash tools/yoko_tsukuru.sh A ／ 続けて B
cd "$(dirname "$0")/.."; set -- "$1"; P=${PY:-python3}
if [ "$1" = A ]; then      # 時間が足りない時は A1（形と絵）→ A2（髪の仕上げ）→ B
  bash tools/yoko_tsukuru.sh A1 && bash tools/yoko_tsukuru.sh A2; exit
elif [ "$1" = A1 ]; then
  $P tools/yoko_head.py >/dev/null 2>&1 && $P tools/yoko_make.py > $WORK/make.log 2>&1 || { tail -4 $WORK/make.log | cut -c1-300; echo SIPPAI; exit 1; }
elif [ "$1" = A2 ]; then
  $P tools/yoko_soto.py naosu yoko_parts && $P tools/yoko_yokogami.py || { echo SIPPAI; exit 1; }
else
  $P tools/yoko_tone.py >/dev/null 2>&1 && $P tools/yoko_iro.py 2>&1 | grep -v WARN && $P tools/yoko_kubi_iro.py && $P tools/yoko_hoho_iro.py && $P tools/yoko_atama.py && $P tools/yoko_blend.py kakeru && $P tools/yoko_soto.py naosu yoko_final && $P tools/yoko_me.py >/dev/null || { echo SIPPAI; exit 1; }
fi

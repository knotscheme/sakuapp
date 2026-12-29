# s7.sh 段 秒 … 七章の模擬を、その段から
S=${S:?作業の置き場}; mkdir -p $S/r; cd "$(dirname "$0")/../rbx"; for f in $1; do (F=$f; [ $f = start ] && F=; export STUB=1 CH=7 HUMAN=${HUMAN:-}; ${F:+env FROM=$F} timeout 110 $S/lune/bin/lune run tests/sim.luau 0 $2 1 x touch > $S/r/s7_$f 2>&1; echo "終了 $?" >> $S/r/s7_$f) & done; wait
for f in $1; do echo "== $f"; grep "道のり\|エラー\|戦いの長さ\|当てた\|終了\|stack\|attempt\|道の外\|行けない\|道が無い" $S/r/s7_$f | cut -c1-260; done

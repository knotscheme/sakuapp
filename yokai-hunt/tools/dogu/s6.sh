cd /home/user/sakuapp/yokai-hunt/rbx
(STUB=1 CH=6 HUMAN=1 HP=${H:-300} timeout 105 $S/lune/bin/lune run tests/sim.luau 0 ${T1:-900} 1 x touch > $S/r/s6a.txt 2>&1)& (STUB=1 CH=6 HUMAN=1 HP=${H:-300} FROM=${F:-last} timeout 105 $S/lune/bin/lune run tests/sim.luau 0 ${T1:-900} 1 x touch > $S/r/s6b.txt 2>&1)& wait
for a in a b; do echo "== $a"; grep -a . $S/r/s6$a.txt | grep "✗\|rror\|エラー\|道のり\|流れ\|倒れた\|映像\|受けた傷\|記録" | tail -n ${N:-14} | cut -c1-420; done

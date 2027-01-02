cd /home/user/sakuapp/yokai-hunt/rbx
r() { timeout 170 $S/lune/bin/lune run tests/sim.luau 0 $1 1 x touch > $S/r/b_$2.txt 2>&1; }
(HUMAN=1 r 420 1) & (CH=2 HUMAN=1 FROM=last r 300 2; CH=3 HUMAN=1 FROM=last r 300 3) & (CH=4 HUMAN=1 FROM=last r 300 4; CH=5 HUMAN=1 FROM=last r 300 5) & (CH=4 HUMAN=1 FROM=kura r 200 4k) & wait
for a in 1 2 3 4 5 4k; do echo "== $a"; grep -a "道のり\|受けた傷\|見切り\|流れ\|エラー\|戦いの長さ" $S/r/b_$a.txt | sort -u | cut -c1-330; done

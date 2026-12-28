S=/tmp/claude-0/s/610201669388/scratchpad; cd /home/user/sakuapp/yokai-hunt/rbx
for q in "$@"; do IFS=: read c t f <<< "$q"; (STUB=1 CH=$c HUMAN=1 FROM=$f timeout 115 $S/lune/bin/lune run tests/sim.luau 0 $t 1 x touch > $S/r/mp_$c$f.log 2>&1) & done; wait 2>/dev/null
for q in "$@"; do IFS=: read c t f <<< "$q"; echo "== $c $f"; grep -a '✗\|地図\|エラー\|attempt' $S/r/mp_$c$f.log | tail -5 | cut -c1-240; done

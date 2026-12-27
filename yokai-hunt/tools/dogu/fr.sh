# bash fr.sh 秒 章:段 ...
S=/tmp/claude-0/s/610201669388/scratchpad; cd /home/user/sakuapp/yokai-hunt/rbx; T=$1; shift
for a in "$@"; do (CH=${a%%:*} FROM=${a##*:} timeout 100 $S/lune/bin/lune run tests/sim.luau ${SK:-0.8} $T 1 x no > $S/r/f${a/:/}.txt 2>&1) & done; wait
for a in "$@"; do echo "== $a"; grep -v "骨のずれ(stud)\|分かれ道\|鬼の手\|切り替え中\|^$" $S/r/f${a/:/}.txt | grep -v 'Main.client.luau"\]:[0-9]*\( function\)*$' | cut -c1-330 | head -${N:-14}; done

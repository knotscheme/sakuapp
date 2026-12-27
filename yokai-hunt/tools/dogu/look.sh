S=/tmp/claude-0/s/610201669388/scratchpad; c=$1; shift; mkdir -p $S/r
for v in "$@"; do T=1 VIEW=$v bash $S/st.sh $c --look > $S/r/st_$v.log 2>&1 & done; wait; for v in "$@"; do grep -H -E "Error|error" $S/r/st_$v.log; done; ls $S/stage${c}_*.jpg

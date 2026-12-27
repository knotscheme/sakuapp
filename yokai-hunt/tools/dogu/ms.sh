S=/tmp/claude-0/s/610201669388/scratchpad; J=$($S/venv/bin/python -c "
import json,sys; q=json.load(open('$S/m$1.json')); print(json.dumps(q[int('$2')::int('$3')]))")
[ $1 = 3 ] && export LEVEL=low BASE=-2.6 || export BASE=16.21
SHOTS="$J" T=1 N=3 bash $S/st.sh $1 --look 2>&1 | grep -i "Error\|assert"

cd /home/user/sakuapp/yokai-hunt; V=$S/venv/bin/python
while [ $# -gt 0 ]; do (CAM="$2" VIEW=$1 timeout 400 $V tools/rbx_village.py --look >/dev/null 2>$S/vv_$1.log || tail -3 $S/vv_$1.log) & shift 2; done; wait; git checkout -q art/rbx/arena.glb

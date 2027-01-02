cd /home/user/sakuapp/yokai-hunt; P=$WORK/venv/bin/python; n=$1
[ "$2" = tex ] && $P tools/make_mob.py $n 2>&1 | grep -i error
$P tools/mob_rig.py $n 2>&1 | grep -i "error\|Trace"; $P tools/mob_motion.py $n; $P tools/test_mob.py $n 2>&1 | tail -8; $P tools/preview_mob.py $n --sheet 2>&1 | tail -2; $P tools/rbx_mob.py $n 2>&1 | tail -3

cd /home/user/sakuapp/yokai-hunt/tools; P=$WORK/venv/bin/python
one(){ [ "$2" = s ] && { $P mob_shape.py $1; $P make_mob.py $1; }; $P mob_rig.py $1; }
for n in $1; do one $n $2 2>&1 | grep -E "Traceback|Error:|三角" & done; wait
$P mob_motion.py | grep -E 'Error|Trace'; $P test_mob.py & (for n in katashiro gaki karakasa kamaitachi; do $P preview_mob.py $n --sheet; done) & wait

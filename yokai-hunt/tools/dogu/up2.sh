S=/tmp/claude-0/s/610201669388/scratchpad; cd /home/user/sakuapp/yokai-hunt
while pgrep -f rbx_slow.py >/dev/null; do sleep 2; done
python3 tools/rbx_slow.py ui/tale_op3.png ui/tale_a4.png ui/tale_b2.png ui/tale_b4.png ui/tale_c3.png && while ! grep -q OK5 $S/r/tfin.txt; do sleep 2; done && python3 tools/rbx_slow.py ui/tale_c4.png && python3 tools/rbx_upload.py && echo ALLUP

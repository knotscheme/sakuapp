cd /home/user/sakuapp/yokai-hunt; (FONTS=$S/fonts_dl/x/package/files timeout 110 $S/venv/bin/python tools/rbx_ui.py >/dev/null 2>&1; timeout 110 python3 tools/rbx_upload.py > $S/r/up.log 2>&1) &
cd rbx; CH=4 HUMAN=1 FROM=last BLADE=hataori timeout 170 $S/lune/bin/lune run tests/sim.luau 0 150 1 x touch > $S/r/s4.log 2>&1 &
BLADE=hataori timeout 170 $S/lune/bin/lune run tests/sim.luau 1 30 1 village touch won > $S/r/sv.log 2>&1 &
wait; tail -2 $S/r/up.log | cut -c1-150; grep -h "rror\|エラー" $S/r/s4.log $S/r/sv.log | cut -c1-250
$S/lune/bin/lune run tests/run.luau 2>&1 | tail -1

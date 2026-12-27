import os; exec(open(os.environ['S']+'/e70.py').read())
ed('rbx/tests/sim.luau',("		shots.fan = function()","""		shots.head = function() Hud.gauge(0.5, "fill"); Hud.tip("頭の上だ。いまのうちに斬れ") end
		shots.leg = function() Hud.gauge(0.5, "fill"); Hud.tip("「跳」で、脚をよじ登れる"); Hud.grip(true) end
		shots.shake = function() Hud.gauge(0.5, "fill"); Hud.tip("気づかれた！　振り落とされる前に「跳」で降りろ"); Hud.cue("jump", 0.5) end
		shots.fan = function()"""))

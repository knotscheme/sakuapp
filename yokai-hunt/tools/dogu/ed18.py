import os; exec(open(os.environ['S']+'/e70.py').read())
ed('tools/rbx_ui.py',("無双斬避見切","無双斬避跳見切"))
ed('rbx/src/client/Hud.luau',('{ "drink", "水", 48, -150, -216, 21 } }','{ "drink", "水", 48, -150, -216, 21 }, { "jump", "跳", 60, -254, -106, 27 } }'),("musou = 130, drink = 300 })","musou = 130, drink = 300, jump = 30 })"))
ed('rbx/tests/sim.luau',("		shots.hud = function()","""		shots.pads = function() -- ボタンの並び。N=0/1: 狩り, 2: 村
			local n = process.env.N or "0"; Hud.look(nil); Hud.guide(nil)
			if n == "2" then Hud.look("ハツと話す", "話す"); Hud.pad.jump.o.Visible = true; Hud.pad.jump.o.Position = rb.UDim2.new(1, -178, 1, -56) else
				Hud.inTown = false; Hud.gauge(0.7); Hud.me(82, 3); for _, q in Hud.pad do q.o.Visible = true end
				Hud.pad.jump.o.Position = n == "0" and rb.UDim2.new(1, -254, 1, -106) or rb.UDim2.new(1, -262, 1, -44)
			end
			tick(1)
		end
		shots.hud = function()"""))

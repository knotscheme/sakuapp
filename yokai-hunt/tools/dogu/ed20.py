import os; exec(open(os.environ['S']+'/e70.py').read())
ed('rbx/src/client/Hud.luau',('{ "jump", "跳", 60, -254, -106, 27 }','{ "jump", "跳", 48, -27, -29, 21 }'))
ed('rbx/tests/sim.luau',('''			Hud.pad.jump.o.Position = town and rb.UDim2.new(1, -178, 1, -56) or n == "0" and rb.UDim2.new(1, -254, 1, -106) or rb.UDim2.new(1, -262, 1, -44)
''',''))

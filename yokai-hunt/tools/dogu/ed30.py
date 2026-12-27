import os; exec(open(os.environ['S']+'/e70.py').read())
ed('rbx/tests/sim.luau',
("air(0.3); Hud.press.jump(true); local hi = air(1); Hud.press.jump(true); Hud.press.jump(true); local hi2 = air(1.2)",
 "local function hop() Hud.press.jump(true); Hud.press.jump(false) end\n		air(0.3); hop(); local hi = air(1); hop(); hop(); local hi2 = air(1.2)"),
("""		local at, f = root().Position, V.new(0, 0, 1)
""","""		do -- 「跳」を押し続けると駆ける。離すと早歩き、跳ばない
			local at0, away = root().CFrame, function() return V.new(1, 0, 0) end
			air(0.3, away); local slow = h.WalkSpeed; Hud.press.jump(true); local lift_ = air(0.6, away); local fast = h.WalkSpeed; Hud.press.jump(false); air(0.3, away); local back = h.WalkSpeed
			ok("「跳」の長押しで駆ける", slow < 12 and fast > 18 and back == slow and lift_ < 0.1, string.format("%.1f → %.1f → %.1f 浮き %.2f", slow / 3.2, fast / 3.2, back / 3.2, lift_)); root().CFrame = at0; air(0.3)
		end
		local at, f = root().Position, V.new(0, 0, 1)
"""))

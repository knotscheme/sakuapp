--!strict
-- 駆ける：「跳」を短く押せば跳び、押し続ければ駆ける。Shift・L3 でも駆ける。息（スタミナ）が切れたら、しばらく早歩き
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(Shared.Config)
local D = C.dash
local Dash: any = { v = 1, on = false, out = false, down = nil :: number?, rest = 0, sprint = false, used = false }
-- 押した・離した。返り値：いま跳ぶか
function Dash.press(d: boolean): boolean
	if d then Dash.down, Dash.used = os.clock(), false; return false end
	local at = Dash.down
	Dash.down = nil
	return at ~= nil and not Dash.used
end
function Dash.clear() Dash.down, Dash.sprint, Dash.used = nil, false, false end
-- 毎コマ。moving: 方向を入れて動ける時。free: 息が減らない所（里）。返り値：駆けているか
function Dash.step(dt: number, moving: boolean, free: boolean?): boolean
	local hold = Dash.down ~= nil and os.clock() - Dash.down > D.hold
	local want = moving and (hold or Dash.sprint)
	if want and hold then Dash.used = true end
	Dash.on = want and not Dash.out
	if Dash.on and not free then
		Dash.v = math.max(0, Dash.v - dt / D.sec / (Dash.long or 1))
		Dash.rest = 0
		if Dash.v <= 0 then Dash.out, Dash.on = true, false end
	else
		Dash.rest += dt
		if Dash.rest > D.wait then Dash.v = math.min(1, Dash.v + dt / D.back) end
		if Dash.out and Dash.v >= D.again then Dash.out = false end
	end
	return Dash.on
end
return Dash

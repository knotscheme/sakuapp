--!strict
-- 駆ける：「避」を押し続ければ駆ける（短く押せば、避けるだけ。避けても息は減る）。Shift・L3 でも駆ける。息（スタミナ）が切れたら、しばらく早歩き
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(Shared.Config)
local D = C.dash
local Dash: any = { v = 1, on = false, out = false, down = nil :: number?, rest = 0, sprint = false }
-- 「避」を押した・離した
function Dash.press(d: boolean) Dash.down = d and os.clock() or nil end
-- 避ける。息が切れていれば避けられない。残りが少なくても、息のある限りは避けられる
function Dash.spend(): boolean
	if Dash.out then return false end
	Dash.v, Dash.rest = math.max(0, Dash.v - D.dodge / (Dash.long or 1)), 0
	if Dash.v <= 0 then Dash.out = true end
	return true
end
function Dash.clear() Dash.down, Dash.sprint = nil, false end
-- 毎コマ。moving: 方向を入れて動ける時。free: 息が減らない所（里）。返り値：駆けているか
function Dash.step(dt: number, moving: boolean, free: boolean?): boolean
	local hold = Dash.down ~= nil and os.clock() - Dash.down > D.hold
	local want = moving and (hold or Dash.sprint)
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

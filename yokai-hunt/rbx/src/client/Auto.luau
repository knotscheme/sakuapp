--!strict
-- 塔の自動対戦：近づく・斬る・避ける・奥義・水。見切りだけは使わない（手で遊ぶ人の強みとして残す）
local C = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")) :: any
local M = C.M
local Dash = require(script.Parent:WaitForChild("Dash")) :: any
local A: any = { on = false, go = nil }
local cued, will, side, swap, wait, hold = false, false, 1, 0, 0, nil :: number?
local function flat(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end
function A.clear(api: any?) cued, hold, A.go = false, nil, nil; if api then api.press(false) end end
-- 毎コマ。api: foe（相手）, at（相手の所）, near（刃の届く遠さ）, cue（合図）, try（技を出す）, press（斬るの押し離し）, st, me。home: 敵のいない時に立つ所
function A.step(r: BasePart, h: Humanoid, dt: number, api: any, set: any, home: Vector3)
	local st, t = api.st, os.clock()
	if st.mode == "down" then A.clear(api) return end
	local foe = api.foe
	local go = Vector3.zero
	if t > swap then swap = t + 2.5 + math.random() * 3; side = math.random() < 0.5 and 1 or -1 end
	if not foe then
		if hold then hold = nil; api.press(false) end
		local v = flat(home - r.Position)
		if v.Magnitude > 2.5 * M then go = v.Unit end
	else
		local v = flat(api.at.Position - r.Position)
		local d = v.Magnitude / M
		local f = v.Magnitude > 0.05 and v.Unit or Vector3.zAxis
		local turn = Vector3.new(f.Z, 0, -f.X) * side
		-- 合図：一度だけ、避けるかどうかを決める。たまに、見逃す
		local k, u = api.cue(r)
		if k and not cued then cued, will = true, math.random() < 0.8 elseif not k then cued = false end
		if k and will and (u or 1) < 0.4 then
			will = false
			if hold then hold = nil; api.press(false) end
			st.tap = (turn - f * 0.35).Unit
			h:Move(Vector3.zero, false) -- 避ける向きは、こちらで決める
			A.go = Vector3.zero
			api.try("dodge")
			st.tap = nil
			wait = t + 0.3
		end
		local hp, top = api.me:GetAttribute("HP") or 100, api.me:GetAttribute("Top") or 100
		local thirsty = set.drink == 1 and hp < top * 0.4 and (api.me:GetAttribute("Drinks") or 0) > 0
		if foe.up or foe.veil then go = turn * 0.8 + f * (d > 7 and 0.6 or -0.3) -- 宙や壁の上：足を止めずに待つ
		elseif thirsty and not k and st.mode == "free" then
			if d > 3.5 or hp < top * 0.25 then api.try("drink"); wait = t + 0.4 else go = -f end
		else
			if d > api.near() + 0.25 then go = f elseif Dash.out and k then go = -f end
			if t > wait and not (k and will) then
				if set.ougi == 1 and (api.me:GetAttribute("Jinki") or 0) >= C.musou.need and d < C.ougi.reach and not foe.fake then api.try("musou"); wait = t + 0.3
				elseif d < api.near() + 0.5 then
					local m = foe.o
					local tame = foe.kind == "ningyo" and foe.hp < 200 or m and m:GetAttribute("Down") or foe.plan and foe.plan.clip == "guard" -- 溜めでしか断てない相手・盾
					if tame or hold then
						if not hold then hold = t; api.press(true) elseif t - hold > 1.0 then hold = nil; api.press(false); wait = t + 0.5 end
					else api.try("attack"); wait = t + 0.1 end
				elseif hold and t - hold > 1.4 then hold = nil; api.press(false) end
			end
		end
	end
	A.go = go.Magnitude > 0.05 and go.Unit or Vector3.zero
	h:Move(A.go, false)
end
return A

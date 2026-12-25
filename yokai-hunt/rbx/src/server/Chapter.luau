--!strict
-- 一章の道の進み方：参道 → 形代の空き地 → 迷い竹（分かれ道三つ）→ 薪割り場 → 切り株の広場
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local C, Path = require(Shared.Config), require(Shared.Path)
local M, P = C.M, C.path
local Mobs = require(script.Parent.Mobs)
local rng = Random.new()
local Chapter = { step = "start", run = 0, meet = nil :: ((string, number, number) -> boolean)? }
local State: Instance
local cast: (string, ...any) -> ()
local heal: () -> ()
local World: any
local hold = 0 -- 飛ばした直後は、位置が届くまで見ない
function Chapter.init(state: Instance, fx: (string, ...any) -> (), h: () -> (), w: any) State, cast, heal, World = state, fx, h, w end
local function set(step: string)
	Chapter.step = step
	State:SetAttribute("Step", step)
	State:SetAttribute("Gate", (P.gates :: any)[step])
	if World.gate then World.gate(step) end
end
local function marks()
	local old, low = State:GetAttribute("Low"), rng:NextInteger(1, 3)
	if low == old then low = low % 3 + 1 end
	local n = State:GetAttribute("Fork") :: number
	for i = 1, 3 do State:SetAttribute("Mark" .. i, i == low and "low" or n == 3 and i == low % 3 + 1 and "none" or "high") end
	State:SetAttribute("Low", low)
	if World.marks then World.marks(function(i: number) return State:GetAttribute("Mark" .. i) end) end
end
local function waves(name: string, list: any, x: number, y: number, r: number, done: () -> ())
	local id = Chapter.run
	task.spawn(function()
		for i, w in list do
			State:SetAttribute("Wave", i)
			local met = {}
			for _, kind in w do
				if not met[kind] and Chapter.meet then met[kind] = true; Chapter.meet(kind, x, y) end
				if Chapter.run ~= id then return end
			end
			for k, kind in w do
				local a = k / #w * 2 * math.pi + rng:NextNumber(-0.4, 0.4)
				local d = #w == 1 and 0 or r * rng:NextNumber(0.55, 0.8)
				cast("mob", Vector3.new(-(x + math.sin(a) * d) * M, 0, (y + math.cos(a) * d) * M), kind)
				task.wait(0.25)
				if Chapter.run ~= id then return end
				Mobs.spawn(kind, x + math.sin(a) * d, y + math.cos(a) * d)
			end
			repeat task.wait(0.2) if Chapter.run ~= id then return end until Mobs.count == 0
			task.wait(i < #list and 0.9 or 1.6)
			if Chapter.run ~= id then return end
		end
		done()
	end)
end
function Chapter.stop() Chapter.run += 1; Mobs.clear(); State:SetAttribute("Gate", nil) end
function Chapter.begin()
	Chapter.stop()
	State:SetAttribute("Fork", 0)
	set("start")
end
function Chapter.spot(): (number, number) local s = (P :: any)[Chapter.step == "glade" and "glade" or Chapter.step] or P.start; return s[1], s[2] end
-- 毎コマ。spots: 狩人の位置（制作時の座標 m）。広場に着いたら true
function Chapter.tick(spots: { { number } }, now: number): boolean
	local far = -1e9
	for _, q in spots do far = math.max(far, q[2]) end
	local s = Chapter.step
	if s == "start" and far > -134.5 then
		set("glade")
		waves("glade", P.waves.glade, 0, -127, 9, function()
			heal()
			State:SetAttribute("Fork", 1)
			set("fork")
			marks()
		end)
	elseif s == "fork" and now > hold then
		for _, q in spots do
			for i, e in Path.forks do
				local dx, dy = e[1] - q[1], e[2] - q[2]
				if dx * dx + dy * dy < 9 then
					hold = now + 1.6
					local n, ok = State:GetAttribute("Fork") :: number, i == State:GetAttribute("Low")
					if ok and n >= P.forks then
						set("yard")
						State:SetAttribute("Wave", 0)
						cast("warp", P.yard[1], P.yard[2], "through")
					else
						if ok then State:SetAttribute("Fork", n + 1) end
						cast("warp", P.fork[1], P.fork[2], ok and "right" or "wrong")
						marks()
						if not ok then
							local id = Chapter.run
							task.delay(1.6, function()
								if Chapter.run ~= id or Chapter.step ~= "fork" or Mobs.count > 3 then return end
								for k = -1, 1, 2 do cast("mob", Vector3.new(-k * 4 * M, 0, -102 * M), "katashiro"); Mobs.spawn("katashiro", k * 4, -102) end
							end)
						end
					end
					return false
				end
			end
		end
	elseif s == "yard" and State:GetAttribute("Wave") == 0 and far > -73 then
		waves("yard", P.waves.yard, 0, -61, 11, function() heal(); set("last") end)
	elseif s == "last" and far > -33.5 then
		return true
	end
	return false
end
return Chapter

--!strict
-- 一章の道の進み方：参道 → 木こりの跡 → 迷い竹 → 形代の待ち伏せ → 薪割り場（餓鬼）→ 木こりの家（敵なし）→ 唐傘 → 折れた斧 → 鎌鼬 → 名寄せ → 切り株の広場
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local C, Path, Trace, Room = require(Shared.Config), require(Shared.Path), require(Shared.Trace), require(Shared.Room)
local House, Stage = require(Shared.House), require(Shared.Stage)
local M, P = C.M, C.path
local Mobs = require(script.Parent.Mobs)
local rng = Random.new()
local Chapter = { level = C.level[1], step = "start", run = 0, meet = nil :: ((string, number, number) -> boolean)?, quiet = nil :: (() -> boolean)?, did = nil :: ((string) -> ())? }
local State: Instance
local cast: (string, ...any) -> ()
local heal: () -> ()
local World: any
local calm: number? = nil -- 薪割り場に着いた時刻。書き付けを読むか、しばらく経つと襲われる
local leftAt: number? = nil -- 最初の一人が家を離れた時刻
local hold = 0 -- 飛ばした直後は、位置が届くまで見ない
function Chapter.init(state: Instance, fx: (string, ...any) -> (), h: () -> (), w: any) State, cast, heal, World = state, fx, h, w end
local function set(step: string)
	Chapter.step = step
	State:SetAttribute("Step", step)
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
			-- 手紙や帳面を開いている間は、敵を出さない（どの章の仕掛けも、ここを通す）
			while Chapter.quiet and not Chapter.quiet() do task.wait(0.1) if Chapter.run ~= id then return end end
			if Chapter.run ~= id then return end
			State:SetAttribute("Wave", i)
			if (Chapter.level.more == 2 or Chapter.level.more == 1 and i == #list) and not C.mobs[w[1]].big and #w < 5 then w = table.clone(w); table.insert(w, w[1]) end -- 難しいほど、群れが大きい
			local met = {}
			for _, kind in w do
				if not met[kind] and Chapter.meet then met[kind] = true; Chapter.meet(kind, x, y) end
				if Chapter.run ~= id then return end
			end
			for k, kind in w do
				local a = k / #w * 2 * math.pi + rng:NextNumber(-0.4, 0.4)
				local d = #w == 1 and 0 or r * rng:NextNumber(0.55, 0.8)
				cast("mob", Stage.at(x + math.sin(a) * d, y + math.cos(a) * d), kind)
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
function Chapter.stop() Chapter.run += 1; Mobs.clear(); end
function Chapter.begin()
	Chapter.stop()
	State:SetAttribute("Fork", 0)
	State:SetAttribute("Traces", "")
	State:SetAttribute("Bowl", 0) -- 欠けた椀：0 落ちている 1 拾った 2 正しい席に置いた
	State:SetAttribute("Deed", false)
	State:SetAttribute("Clues", "")
	calm, leftAt = nil, nil
	set("start")
	Chapter.resume()
end
-- 控え：落ち着いている段だけを残す。敵の出ている間に落ちたら、その手前から
Chapter.safe = { trace = true, fork = true, yard = true, hut = true, out = true, axe = true, wind = true, name = true, last = true } :: { [string]: boolean }
Chapter.keys = { "Fork", "Bowl", "Deed", "Clues" } :: { string }
Chapter.from = nil :: any
Chapter.mend = nil :: ((string) -> ())? -- 途中だった仕掛けを、動かす前へ戻す
function Chapter.snap(): any
	local s = Chapter.step
	if not Chapter.safe[s] or (State:GetAttribute("Wave") or 0) ~= 0 or Mobs.count > 0 then return nil end
	local at = {}
	for _, k in Chapter.keys do at[k] = State:GetAttribute(k) end
	return { step = s, at = at }
end
function Chapter.resume()
	local q = Chapter.from
	Chapter.from = nil
	if typeof(q) ~= "table" or not Chapter.safe[q.step] or typeof(q.at) ~= "table" then return end
	for _, k in Chapter.keys do if q.at[k] ~= nil then State:SetAttribute(k, q.at[k]) end end
	if Chapter.mend then Chapter.mend(q.step) end
	set(q.step)
	if Stage.n == 1 and q.step == "fork" then marks() end
end
function Chapter.spot(): (number, number) local s = (P :: any)[Chapter.step] or P.start; return s[1], s[2] end
local function clue(id: string)
	local got = string.split(State:GetAttribute("Clues") :: string, ",")
	if table.find(got, id) then return end
	table.insert(got, id)
	State:SetAttribute("Clues", table.concat(got, ","))
end
local CLUE = {} :: { [string]: boolean }
for _, q in Room.clues do CLUE[q[1]] = true end
local function near(x: number, y: number, lx: number, ly: number): boolean
	local a, b = Room.at(lx, ly)
	return (a - x) ^ 2 + (b - y) ^ 2 < 20
end
-- 名寄せ：三つの欄のうち、いくつ合っているか。どれが違うかは教えない
function Chapter.name(a: any): number
	if Chapter.step ~= "name" or typeof(a) ~= "table" then return -1 end
	local n = 0
	for i, q in Room.note do if a[i] == q.ok then n += 1 end end
	if n == #Room.note then set("last") end
	return n
end
-- 調べた。みんなで合わせて進む
function Chapter.look(what: string, x: number, y: number)
	if what == "memo" and Chapter.step == "yard" and calm then calm = -1e9 end
	if CLUE[what] then
		if what == "deed" then
			if State:GetAttribute("Bowl") ~= 2 then return end
			clue(what)
			if not State:GetAttribute("Deed") then State:SetAttribute("Deed", true); if Chapter.step == "hut" then set("out") end end
			return
		end
		clue(what)
		return
	end
	if what == "bowl" and State:GetAttribute("Bowl") == 0 and near(x, y, Room.bowl[1], Room.bowl[2]) then State:SetAttribute("Bowl", 1) return end
	local seat = tonumber(string.match(what, "^seat(%d)$"))
	if seat and House.seat[seat] then
		if State:GetAttribute("Bowl") ~= 1 or not near(x, y, House.seat[seat][1], House.seat[seat][2]) then return end
		if seat == Room.seat then State:SetAttribute("Bowl", 2) else State:SetAttribute("Bowl", 0) end
		cast("seat", seat, seat == Room.seat)
		return
	end
	local axe = tonumber(string.match(what, "^axe(%d)$"))
	if axe and Room.axes[axe] then
		local q = Room.axes[axe]
		if Chapter.step ~= "axe" or (q[1] - x) ^ 2 + (q[2] - y) ^ 2 > 20 then return end
		cast("axe", axe, axe == Room.axe)
		if axe == Room.axe then State:SetAttribute("Wave", 0); set("wind") end
		return
	end
	local i = tonumber(string.match(what, "^trace(%d)$"))
	local q = i and Trace.list[i]
	if not q or Chapter.step ~= "trace" or (q.x - x) ^ 2 + (q.y - y) ^ 2 > 16 then return end
	local got = string.split(State:GetAttribute("Traces") :: string, ",")
	if got[1] == "" then got = {} end
	if table.find(got, tostring(i)) then return end
	table.insert(got, tostring(i))
	State:SetAttribute("Traces", table.concat(got, ","))
	if #got >= #Trace.list then
		local id = Chapter.run
		task.delay(7, function() -- 言葉を読み終える間
			if Chapter.run ~= id then return end
			State:SetAttribute("Fork", 1)
			set("fork")
			marks()
		end)
	end
end
-- 毎コマ。spots: 狩人の位置（制作時の座標 m）。広場に着いたら true
function Chapter.tick(spots: { { number } }, now: number): boolean
	local far = -1e9
	for _, q in spots do far = math.max(far, q[2]) end
	local s = Chapter.step
	if s == "start" and far > -134.5 then
		set("trace")
	elseif s == "fork" and now > hold then
		for _, q in spots do
			for i, e in Path.forks do
				local dx, dy = e[1] - q[1], e[2] - q[2]
				if dx * dx + dy * dy < 9 then
					hold = now + 1.6
					local n, ok = State:GetAttribute("Fork") :: number, i == State:GetAttribute("Low")
					if ok and n >= P.forks then
						set("glade")
						cast("warp", P.fork[1], P.fork[2], "paper")
						local id = Chapter.run
						task.delay(6.5, function() -- ここで初めて襲われる
							if Chapter.run ~= id then return end
							waves("glade", P.waves.glade, 0, -104, 9, function()
								heal()
								State:SetAttribute("Wave", 0)
								calm = nil
								set("yard")
								cast("warp", P.yard[1], P.yard[2], "through")
							end)
						end)
					else
						if ok then State:SetAttribute("Fork", n + 1) end
						cast("warp", P.fork[1], P.fork[2], ok and "right" or "wrong")
						marks()
					end
					return false
				end
			end
		end
	elseif s == "yard" and State:GetAttribute("Wave") == 0 and far > -73 then
		calm = calm or now
		if now - (calm :: number) < P.calm then return false end
		State:SetAttribute("Wave", -1)
		waves("yard", P.waves.yard, 0, -61, 10, function() heal(); State:SetAttribute("Wave", 0); set("hut") end)
	elseif s == "out" then -- 全員が家を出て、薪割り場へ戻ったら、傘が鳴る
		local all, any = true, false
		for _, q in spots do if q[1] < -11.4 then all = false else any = true end end
		leftAt = any and (leftAt or now) or nil
		if any and (all or now - (leftAt :: number) > 25) then
			leftAt = nil
			set("rain")
			waves("rain", P.waves.rain, 0, -61, 9, function() heal(); State:SetAttribute("Wave", 0); set("axe") end)
		end
	elseif s == "wind" and State:GetAttribute("Wave") == 0 then
		for _, q in spots do
			if (q[1] - 12) ^ 2 + (q[2] + 40) ^ 2 < 36 then
				State:SetAttribute("Wave", -1)
				waves("wind", P.waves.wind, 12, -40, 5, function() heal(); State:SetAttribute("Wave", 0); set("name") end)
				break
			end
		end
	elseif s == "last" then
		if Chapter.quiet and not Chapter.quiet() then return false end
		for _, q in spots do -- 入口を走り抜けた後でも始まるように、輪ではなく線で見る
			if q[2] > P.door[2] - 1.5 then return true end
		end
	end
	return false
end
Chapter.set, Chapter.waves, Chapter.clue = set, waves, clue
return Chapter

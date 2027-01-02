--!strict
-- 二章・三章の進み方。Chapter の表を書き換えるので、呼ぶ側（Main）は章を気にしなくてよい。
-- どの仕掛けも Chapter.waves を通すので、手紙や札を閉じるまで敵は現れない
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local C, Stage = require(Shared.Config), require(Shared.Stage)
local Mobs = require(script.Parent.Mobs)
local M = C.M
local clock = function() return workspace:GetServerTimeNow() end
return function(Chapter: any, State: Instance, cast: (string, ...any) -> (), heal: () -> ())
	local n = Stage.n
	if n == Stage.tou then require(script.Parent.Tou)(Chapter, State, cast, heal) return end
	local Story = require(Shared.Story)[n]
	local pt: any = Stage.path.pt
	local set, waves = Chapter.set, Chapter.waves
	local function get(k: string): any return State:GetAttribute(k) end
	local function put(k: string, v: any) State:SetAttribute(k, v) end
	-- 段階が変わっていなければ、少し後に続ける
	local function later(sec: number, f: () -> ())
		local id = Chapter.run
		task.delay(sec, function() if Chapter.run == id then f() end end)
	end
	-- 読み終えてから
	local function calm(sec: number, f: () -> ())
		local id = Chapter.run
		task.spawn(function()
			task.wait(sec)
			while Chapter.run == id and Chapter.quiet and not Chapter.quiet() do task.wait(0.1) end
			if Chapter.run == id then f() end
		end)
	end
	local function move(p: string) cast("warp", pt[p][1], pt[p][2], p) end -- 部屋が離れている章：暗転して、次の部屋の入り口へ
	local function done(step: string, p: string?): () -> () return function() heal(); put("Wave", 0); set(step); if p then move(p) end end end
	local function has(id: string): boolean return table.find(string.split(get("Clues"), ","), id) ~= nil end
	local function got(id: string): boolean -- 一つ見つけた。初めてなら true
		if has(id) then return false end
		Chapter.clue(id)
		return true
	end
	local function near(name: string, x: number, y: number, r: number?): boolean
		local q = pt[name]
		return q ~= nil and (q[1] - x) ^ 2 + (q[2] - y) ^ 2 < (r or 4.5) ^ 2
	end
	local boss: any = nil
	Chapter.boss = nil
	Chapter.fightAt = 0
	Mobs.beaten = function(m: any)
		if m ~= boss then return end
		Chapter.fightSec = math.floor(clock() - Chapter.fightAt); Chapter.fightCs = math.floor((clock() - Chapter.fightAt) * 100)
		set("purge")
	end
	local function fight(kind: string, x: number, y: number)
		set("boss")
		put("Wave", -1)
		calm(0.6, function()
			if Chapter.meet then Chapter.meet(kind, x, y) end
			if Chapter.step ~= "boss" then return end
			Chapter.fightAt = clock()
			boss = Mobs.spawn(kind, x, y, math.pi)
			Chapter.boss = boss
			cast("boss", kind)
		end)
	end
	function Chapter.purged() -- 全員が最後の一太刀を振った
		local m = boss
		if not m then return end
		local x, z = Mobs.where(m)
		Chapter.at = Vector3.new(x, Stage.y(z), z)
		Mobs.finish(m)
	end
	function Chapter.spot(): (number, number) local s = Stage.P[Chapter.step] or Stage.P.start; return s[1], s[2] end
	function Chapter.name(a: any): number
		if Chapter.step ~= "name" or typeof(a) ~= "table" then return -1 end
		local k = 0
		for i, q in Story.note do if a[i] == q.ok then k += 1 end end
		if k == #Story.note then set("last") end
		return k
	end
	local base = Chapter.stop
	local last = 0 -- 続けて鳴らさない
	local missed = 0
	function Chapter.begin()
		base()
		boss, Chapter.boss = nil, nil
		last, missed = 0, 0
		for k, v in { Wave = 0, Clues = "", Traces = "", Pond = false, Bell = 0, Crank = 0, Water = "high", Rung = "", Verse = 1, Lamp = false, Crane = 0 } :: { [string]: any } do put(k, v) end
		set("start")
		Chapter.resume()
	end

	Chapter.keys = { "Clues", "Pond", "Bell", "Crank", "Water" }
	if n == 2 then
		Chapter.safe = { yard = true, hall = true, brush = true, chant = true, bell = true, seat = true, name = true, last = true }
		Chapter.mend = function(s: string)
			if s == "bell" then put("Bell", 0) end
			put("PondAt", clock() - 60); put("BellAt", clock() - 60)
		end
		function Chapter.look(what: string, x: number, y: number)
			local s = Chapter.step
			local i = tonumber(string.match(what, "^trace(%d)$"))
			if i and s == "yard" then
				if not near(({ "anvil", "rock", "logs" })[i] or "", x, y) then return end
				local l = get("Traces")
				if string.find(l, tostring(i)) then return end
				put("Traces", l .. i)
				if #get("Traces") >= 3 then calm(1.0, function() set("forge"); waves("forge", { { "datara" } }, 0, -90, 0, done("hall")) end) end
			elseif (what == "form" or what == "diary" or what == "diary2") and near(what, x, y) then
				if got(what) and s == "hall" and has("form") and has("diary") and has("diary2") then set("brush") end
			elseif s == "brush" and string.match(what, "^brush%d$") and near("form", x, y, 5) then
				if what ~= "brush2" then cast("brush", false) return end
				cast("brush", true)
				Chapter.clue("brush")
				set("chant")
			elseif s == "bell" and what == "sluice" and near(what, x, y) and not get("Pond") then
				put("Pond", true)
				put("PondAt", clock())
			elseif s == "bell" and what == "winch" and near(what, x, y) and get("Bell") == 0 then
				if not get("Pond") or clock() - get("PondAt") < 5 then cast("winch", get("Pond")) return end
				put("BellAt", clock())
				put("Bell", 1)
				later(8.5, function()
					put("Bell", 2)
					cast("toll", "first")
					calm(3.0, function() set("crows"); waves("crows", { { "karasu" }, { "karasu", "karasu" } }, 0, -44, 8, done("seat")) end)
				end)
			elseif s == "seat" and what == "bell" and near(what, x, y, 5) then got("bell")
			elseif s == "seat" and what == "seat" and near(what, x, y) and has("bell") then
				Chapter.clue("voice")
				set("name")
				cast("memory", "ryonen")
			elseif s == "boss" and (what == "bangi1" or what == "bangi2") and near(what, x, y) then
				if clock() - last < 2.6 or (get("Bell") :: number) >= 3 then return end
				last = clock()
				cast("bangi", what)
				later(0.7, function() -- 板木に、鐘が答える
					if Chapter.step ~= "boss" then return end
					local hit = Mobs.bell()
					cast("toll", hit and "fall" or "none")
					if hit and boss and (boss.bells or 0) >= C.foe.tengu.bells then later(1.2, function() put("Bell", 3); cast("toll", "crack") end) end
				end)
			end
		end
		function Chapter.tick(spots: { { number } }, now: number): boolean
			local s, far, out = Chapter.step, -1e9, false
			for _, q in spots do far = math.max(far, q[2]); if q[1] > -17.5 then out = true end end
			if s == "start" and far > -113 then set("yard")
			elseif s == "chant" and get("Wave") == 0 and out and Chapter.quiet() then
				put("Wave", -1)
				waves("chant", { { "mokugyo", "mokugyo", "mokugyo" }, { "mokugyo", "katashiro", "mokugyo", "katashiro", "mokugyo" } }, 0, -44, 8, done("bell"))
			elseif s == "last" and far > -1.5 then fight("tengu", 0, 16) end
			return false
		end
		return
	end

	---------------------------------------------------------------- 催しの討伐：参道を上り、頂へ踏み入ると始まる
	if n == Stage.raid then
		Chapter.keys = { "Clues" }
		Chapter.safe = {}
		function Chapter.look() end
		function Chapter.tick(spots: { { number } }): boolean
			if Chapter.step == "start" then
				for _, q in spots do if q[2] > pt.enter[2] - 1 then fight("shishi", pt.boss[1], pt.boss[2]) break end end
			end
			return false
		end
		return
	end

	---------------------------------------------------------------- 四章
	if n == 4 then
		Chapter.keys = { "Clues", "Lamp", "Crane" }
		Chapter.safe = { field = true, web = true, house = true, kura = true, stair = true, loom = true, wish = true, name = true, last = true }
		Chapter.mend = function(s: string) if s == "loom" then put("Crane", 0) end end
		local read = false
		local HI = { hi1 = true, hi2 = true, hi3 = true }
		function Chapter.look(what: string, x: number, y: number)
			local s = Chapter.step
			if (what == "soba" or what == "haha" or what == "kinu") and near(what, x, y) then
				if got(what) and s == "field" and has("soba") and has("haha") and has("kinu") then
					calm(1.2, function() if Chapter.step == "field" then set("momen"); waves("momen", { { "momen" }, { "momen", "momen" } }, 0, -142, 6.4, done("web")) end end)
				end
			elseif s == "house" and what == "door" and near("door", x, y, 5) then
				set("kura")
				cast("warp", 0, 27, "house")
			elseif HI[what] and near(what, x, y) then got(what)
			elseif s == "stair" and what == "kuraOut" and near("kuraOut", x, y, 6) and has("hi2") then
				set("loom")
				cast("warp", 0, 77.8, "loom")
			elseif s == "loom" and what == "cloth" and near("cloth", x, y, 5) then got("cloth")
			elseif s == "loom" and string.match(what, "^peg%d$") and near("peg", x, y) and get("Wave") == 0 and get("Crane") == 0 then
				local i = tonumber(string.sub(what, 4)) :: number
				if i > 3 or not has("hi" .. i) then return end
				if i ~= 2 then -- 柄が合わない。人形が、間違いを直しに来る
					missed += 1
					cast("woven", false, i, missed)
					put("Wave", -1)
					waves("miss", { { "ningyo" } }, 0, 82, 3, function() heal(); put("Wave", 0) end)
					return
				end
				put("Crane", 1)
				put("CraneAt", clock())
				cast("woven", true, i)
				Chapter.clue("crane")
				calm(6.5, function()
					set("doll")
					waves("doll", { { "ningyo" }, { "ningyo", "ningyo" } }, 0, 82, 3.4, done("wish"))
				end)
			elseif s == "wish" and what == "andon" and near("andon", x, y) then put("Lamp", true)
			elseif s == "wish" and string.match(what, "^wish%d$") and near("desk", x, y, 5) and get("Lamp") then
				local ok = what == "wish2"
				cast("wish", ok)
				if ok and not read then
					read = true
					Chapter.clue("wish")
					later(5.6, function() read = false; if Chapter.step == "wish" then set("name") end end)
				end
			elseif s == "last" and what == "ladder" and near("ladder", x, y, 5) then
				set("down")
				cast("warp", 0, 137.4, "attic")
				later(1.6, function() fight("jorogumo", 0, 155) end)
			end
		end
		function Chapter.tick(spots: { { number } }, now: number): boolean
			local s, far, deep = Chapter.step, -1e9, -1e9
			for _, q in spots do if q[2] < 0 then far = math.max(far, q[2]) elseif q[2] < 60 then deep = math.max(deep, q[2]) end end
			if s == "start" and far > -152 then set("field")
			elseif s == "web" and far > -86.6 then set("house")
			elseif s == "kura" and deep > 33 and Chapter.quiet() then
				set("dig")
				waves("dig", { { "tsuchigumo" } }, 0, 46, 0, done("stair"))
			end
			return false
		end
		return
	end

	---------------------------------------------------------------- 五章
	if n == 5 then
		Chapter.keys = { "Clues", "Light", "Tea", "Snow", "Told" }
		Chapter.safe = { lamp = true, door = true, hall = true, inn = true, guest = true, talk = true, mirror = true, snow = true, name = true, last = true }
		put("Light", 0); put("Tea", 0); put("Snow", false); put("Told", 0)
		local begin = Chapter.begin
		function Chapter.begin()
			put("Light", 0); put("Tea", 0); put("Snow", false); put("Told", 0) -- Light: 0 落ちている 1 手に持つ 2 揚屋に戻した / Told: 1 告げる 2 黙る
			begin()
		end
		Chapter.mend = function(s: string)
			if s == "lamp" then put("Light", 0) elseif s == "guest" then put("Tea", 0) end
		end
		local HOOK = { h1 = true, h2 = true, hook = true }
		function Chapter.look(what: string, x: number, y: number)
			local s = Chapter.step
			if s == "lamp" and what == "fall" and near("fall", x, y) then
				got("fall")
				if get("Light") == 0 and get("Wave") == 0 then put("Light", 1); cast("lamp", 1) end
			elseif s == "lamp" and HOOK[what] and near(what, x, y, 5) and get("Light") == 1 and get("Wave") == 0 then
				if what ~= "hook" then -- 縁の無い軒では、灯が細って消える。消えた灯の匂いに、化けた提灯が寄る
					missed += 1
					put("Light", 0)
					cast("lamp", 0, what, missed)
					put("Wave", -1)
					waves("miss", { { "chochin" } }, 0, -166, 3.4, function() heal(); put("Wave", 0) end)
					return
				end
				put("Light", 2)
				put("LightAt", clock())
				cast("lamp", 2)
				Chapter.clue("rope")
				calm(5.4, function() set("shami"); waves("shami", { { "shamisen" }, { "shamisen", "chochin" }, { "shamisen", "shamisen" } }, 0, -146, 4.2, done("door")) end)
			elseif s == "door" and what == "door" and near("door", x, y, 6) then
				set("hall")
				cast("warp", 0, -85.6, "hall")
			elseif s == "inn" and what == "sham" and near("sham", x, y, 5) then got("sham")
			elseif s == "inn" and what == "hallOut" and near("hallOut", x, y, 6) then
				set("guest")
				cast("warp", 0, -17.4, "room")
			elseif s == "guest" and what == "kage" and near("room", x, y, 9) then got("kage")
			elseif s == "guest" and what == "kettle" and near("kettle", x, y) and get("Tea") == 0 then put("Tea", 1)
			elseif s == "guest" and string.match(what, "^seat%d$") and near(what, x, y, 4) and get("Tea") == 1 then
				if what ~= "seat3" then missed += 1; cast("tea", false, missed) return end -- 湯呑みは、もう満ちている
				put("Tea", 2)
				cast("tea", true)
				Chapter.clue("tea")
				calm(4.2, function() set("talk"); calm(1.0, function() set("mirror") end) end)
			elseif s == "mirror" and what == "roomOut" and near("roomOut", x, y, 6) then cast("warp", 0, 15.4, "mirror")
			elseif s == "mirror" and string.match(what, "^mir%d$") and near(what, x, y, 4.5) then
				if what ~= "mir6" then cast("glass", false, what) return end
				put("Snow", true)
				put("SnowAt", clock())
				cast("glass", true, what)
				Chapter.clue("yuki")
				later(3.4, function() set("snow") end)
			elseif s == "snow" and what == "oka" and near("oka", x, y, 6) then
				set("name")
				cast("warp", 0, 82.4, "garden")
				cast("memory", "shino")
			elseif s == "last" and (what == "tell1" or what == "tell2") and near("call", x, y, 6) and get("Told") == 0 then
				local k = tonumber(string.sub(what, 5)) :: number
				put("Told", k)
				cast("told", k)
				set("down")
				calm(k == 1 and 7.0 or 5.5, function() fight("honeonna", 0, 111) end)
			end
		end
		function Chapter.tick(spots: { { number } }, now: number): boolean
			local s, far, deep = Chapter.step, -1e9, -1e9
			for _, q in spots do if q[2] < -110 then far = math.max(far, q[2]) elseif q[2] < -30 then deep = math.max(deep, q[2]) end end
			if s == "start" and far > -186 then set("street"); waves("street", { { "chochin" }, { "chochin", "chochin" } }, 0, -174, 3.6, done("lamp"))
			elseif s == "hall" and deep > -78 and Chapter.quiet() then
				set("oboro")
				waves("oboro", { { "oboro" } }, 0, -56, 0, done("inn"))
			end
			return false
		end
		return
	end

	---------------------------------------------------------------- 六章
	if n == 6 then
		Chapter.keys = { "Clues", "Ura", "Room", "Hole" }
		Chapter.safe = { sato = true, door = true, zen = true, zenOut = true, rooms = true, rouka = true, kane = true, hole = true, name = true, last = true }
		local KIND = { "andon", "zabu", "wan", "jiku" }
		local bag, rng = {} :: { string }, Random.new()
		-- 長い膳は、灯りが消えた後、六人と一緒に、無くなっている
		local function table_(on: boolean)
			local map = workspace:FindFirstChild("Map")
			for _, o in map and map:GetChildren() or {} do
				if o.Name == "Block" and o:IsA("BasePart") and math.abs(o.Position.X) < 1 * M and math.abs(o.Position.Z + 121 * M) < 1 * M then o.CanCollide, o.CanQuery = on, on end
			end
		end
		local function odd() -- どちらの座敷が、どこか一つ違っているか
			if #bag == 0 then bag = table.clone(KIND) end
			put("Odd", (rng:NextNumber() < 0.5 and "L:" or "R:") .. table.remove(bag, rng:NextInteger(1, #bag)) :: string)
		end
		local function fresh()
			put("Ura", false); put("UraAt", 0); put("Room", 0); put("Odd", ""); put("Dark", 0); put("Hole", false); put("Hush", 0)
			table_(true)
		end
		fresh()
		local spotAt: { { number } }, grabbed = {}, {}
		local begin = Chapter.begin
		function Chapter.begin() fresh(); begin() end
		Chapter.mend = function(s: string)
			table_(s == "sato" or s == "door" or s == "zen")
			if s == "rooms" and get("Room") > 0 then odd() end
		end
		function Chapter.name(a: any): number -- 名は、どこにも残っていない。白いまま閉じるのが、答え
			if Chapter.step ~= "name" or typeof(a) ~= "table" then return -1 end
			for i = 1, 3 do if a[i] ~= 0 then return 0 end end
			if not has("dochou") then return -1 end
			set("last")
			return 3
		end
		function Chapter.look(what: string, x: number, y: number)
			local s = Chapter.step
			if s == "sato" and what == "smith" and near("smith", x, y) then got("ro")
			elseif s == "sato" and what == "tea" and near("tea", x, y) then got("dango")
			elseif s == "sato" and what == "bell" and near("bell", x, y) and has("ro") and has("dango") and get("Ura") ~= true then
				put("UraAt", clock())
				put("Ura", true)
				cast("k6_kane", 1)
				set("ura")
				calm(6.5, function() waves("ura", { { "nunobito" }, { "nunobito", "nunobito" } }, 0, -197, 3.2, done("door")) end)
			elseif s == "door" and what == "door" and near("door", x, y, 6) then
				set("zen")
				cast("warp", 0, -131, "zen")
			elseif s == "zen" and what == "drink" and near("zen", x, y, 5) then -- 飲めば、部屋の始めへ戻る
				missed += 1
				cast("k6_drink", missed)
				cast("warp", 0, -131, "again")
			elseif s == "zen" and what == "sit" and near("zen", x, y, 5) then
				Chapter.clue("wan")
				set("rise")
				later(2.2, function() table_(false) end)
				calm(5.0, function() waves("rise", { { "nunobito", "nunobito" }, { "nunobito", "nunobito", "nunobito" } }, 0, -120, 3.2, done("zenOut")) end)
			elseif s == "zenOut" and what == "zenOut" and near("zenOut", x, y, 6) then
				put("Room", 0)
				put("Odd", "")
				set("rooms")
				cast("warp", 0, -70.4, "room")
			elseif s == "rooms" and (what == "fuL" or what == "fuR") and near(what, x, y, 4.5) and get("Wave") == 0 then
				local k = get("Room")
				local ok = k == 0 or string.sub(get("Odd"), 1, 1) == string.sub(what, 3, 3)
				if not ok then missed += 1 end
				if k >= 3 and ok then
					Chapter.clue("same")
					set("rouka")
					cast("warp", 0, -35.4, "rouka")
					return
				end
				if ok then put("Room", k + 1) end
				odd()
				cast("k6_same", k > 0 and ok, k == 0, missed)
				cast("warp", 0, -70.4, "room")
				if k == 2 and ok then -- 二つ続けて違いを見つけると、障子が、手を伸ばしてくる
					put("Wave", -1)
					calm(3.0, function() waves("hands", { { "teshoji" }, { "teshoji", "teshoji" } }, 0, -65, 2.6, function() heal(); put("Wave", 0) end) end)
				end
			elseif s == "kane" and what == "bell2" and near("bell2", x, y, 5) then
				put("Hole", true)
				Chapter.clue("ana")
				cast("k6_kane", 2)
				set("hole")
			elseif s == "hole" and what == "hole" and near("hole", x, y, 6) then
				set("name")
				cast("warp", 0, 94.4, "ana")
			elseif s == "name" and what == "dochou" and near("dochou", x, y, 5) then got("dochou")
			elseif s == "last" and what == "last" and near("dochou", x, y, 9) then
				set("down")
				calm(1.2, function() fight("gashadokuro", 0, 110) end)
			end
		end
		function Chapter.tick(spots: { { number } }, now: number): boolean
			local s, far, deep = Chapter.step, -1e9, -1e9
			for _, q in spots do if q[2] < -170 then far = math.max(far, q[2]) elseif q[2] > -50 and q[2] < 60 then deep = math.max(deep, q[2]) end end
			if s == "start" and far > -222 then set("sato")
			elseif s == "rouka" then
				-- 灯りが消える。動く者は、壁の手に掴まれる
				local d = now - get("Dark")
				local k = #grabbed
				if d > 3.8 and (k == 0 and deep > -25 or k == 1 and deep > -3) then
					put("Dark", now)
					grabbed[k + 1] = {}
					spotAt = {}
					cast("k6_dark", k + 1)
				elseif d > 1.3 and d < 3.8 and k > 0 then
					if #spotAt ~= #spots then spotAt = spots; return false end
					for i, q in spots do
						local p = spotAt[i]
						if (q[1] - p[1]) ^ 2 + (q[2] - p[2]) ^ 2 > 0.45 ^ 2 and now > (grabbed[k][i] or 0) then
							grabbed[k][i] = now + 1.1
							spotAt[i] = q
							cast("k6_grab", Stage.at(q[1], q[2]))
							if Chapter.hurt then Chapter.hurt(q[1], q[2], 8) end
						end
					end
				end
				if deep > 19 and Chapter.quiet() then
					set("nushi")
					waves("nushi", { { "yanushi" } }, 0, 29, 0, done("kane"))
				end
			end
			if s ~= "rouka" and #grabbed > 0 and s ~= "nushi" then grabbed = {} end
			return false
		end
		return
	end

	---------------------------------------------------------------- 七章：潮の道・干潟・灯台の合図・光の当たる海坊主
	if n == 7 then
		local Umi = require(Shared.Umi) :: any
		Chapter.keys = { "Clues", "Water" }
		Chapter.safe = { mura = true, shio = true, watari = true, haka = true, fune = true, todai = true, toma = true, name = true, last = true }
		local tower = pt.todai
		local beam, aim, hand, since, seen = 0, 0, -99, 0, 0 -- 今の向き, 回したい向き, 人が回した時刻, 海坊主が現れた時刻, 前の時刻
		local function fresh() beam, aim, hand, since, seen = 0, 0, -99, 0, 0; put("Hi", ""); put("Beam", 0); put("Keeper", false) end
		fresh()
		local begin = Chapter.begin
		function Chapter.begin() fresh(); begin() end
		Chapter.mend = function(s: string) put("Water", (s == "mura" or s == "shio" or s == "start") and "high" or "low"); put("Hi", "") end
		-- 光が当たっている間だけ、刃が通る。膝をついている間は、いつでも通る
		Mobs.light = function(m: any): boolean return m.kind ~= "umibozu" or m.lit == true or m.over == true or m.plan.clip == "kneel" end
		function Chapter.look(what: string, x: number, y: number)
			local s = Chapter.step
			if s == "mura" and what == "namie" and near("namie", x, y) then
				got("namie")
				set("shio")
			elseif s == "shio" and what == "kui" and near("shell", x, y, 6) then got("kui")
			elseif s == "shio" and what == "wataru" and near("shell", x, y, 6) then
				if not Umi.open(clock()) then missed += 1; cast("k7_shio", false, missed) return end
				Chapter.clue("kui")
				put("Water", "low")
				cast("k7_shio", true)
				set("watari")
			elseif s == "fune" and what == "mizu" and near("fune", x, y, 5) then -- 水が静まって、船底の名が映った
				Chapter.clue("fune")
				cast("k7_na")
				set("todai")
			elseif s == "todai" and what == "agaru" and near("door", x, y, 6) then -- 灯台の中へ
				set("toma")
				cast("warp", 0.2, 169.6, "toma")
			elseif s == "toma" and what == "nisshi" and near("nisshi", x, y, 4) then got("nisshi"); Chapter.clue("nisshi")
			elseif (s == "toma" or s == "name") and what == "kuji" and near("kuji", x, y, 4) then Chapter.clue("kuji")
			elseif (s == "last" or s == "boss") and what == "oriru" and near("ana", x, y, 6) then cast("warp", -6.4, -17.4, "oriru")
			elseif s == "toma" and (what == "hiS" or what == "hiL") and near("hi", x, y, 4) then
				if clock() - last < 0.5 then return end
				last = clock()
				local q = get("Hi") .. string.sub(what, 3)
				put("Hi", q)
				cast("k7_hi", string.sub(what, 3))
				if #q < 3 then return end
				if q ~= "SLS" then
					missed += 1
					later(1.6, function() put("Hi", ""); cast("k7_none", missed) end)
					return
				end
				set("reply")
				later(2.4, function() cast("k7_reply") end)
				calm(7.5, function() Chapter.clue("hi"); set("name") end)
			elseif s == "boss" and string.sub(what, 1, 5) == "beam:" and near("door", x, y, 5) then -- 光の担当。見ている方へ、灯りを回す
				local a = tonumber(string.sub(what, 6))
				if a and a == a then aim, hand = math.clamp(a, -Umi.EDGE, Umi.EDGE), clock() end
			end
		end
		local function shine(m: any, now: number, many: boolean)
			local dt = math.clamp(now - seen, 0, 0.5)
			seen = now
			local x, z = Mobs.where(m)
			local to = Umi.dir(tower, -x / M, z / M)
			local keeper = many and now - hand < 1.2
			if get("Keeper") ~= keeper then put("Keeper", keeper) end
			if since == 0 then since = now end
			if not keeper then -- 一人なら、自動で巡る。膝をついている間は、離れない
				local e = (now - since) % (Umi.ON + Umi.OFF)
				local on = e < Umi.ON or m.plan.clip == "kneel" or m.over
				aim = on and to or (math.floor((now - since) / (Umi.ON + Umi.OFF)) % 2 == 0 and to + 20 or to - 20)
			end
			local v = (keeper and 26 or 16) * dt
			beam += math.clamp(aim - beam, -v, v)
			put("Beam", math.floor(beam * 10 + 0.5) / 10)
			local lit = Umi.hit(tower, beam, -x / M, z / M)
			if lit ~= m.lit then m.lit = lit; m.o:SetAttribute("Lit", lit and 1 or 0); cast("k7_lit", lit) end
		end
		function Chapter.tick(spots: { { number } }, now: number): boolean
			local s, far = Chapter.step, -1e9
			for _, q in spots do if q[2] < 120 then far = math.max(far, q[2]) end end -- 灯台の中（y 172）は、数えない
			if s == "start" and far > -194 then set("mura")
			elseif s == "watari" and far > -117 then set("funa"); waves("funa", { { "funayurei" }, { "funayurei", "funayurei" } }, 0, -99, 7, done("iso"))
			elseif s == "iso" and get("Wave") == 0 and Chapter.quiet() then put("Wave", -1); waves("iso", { { "isonade" } }, 0, -94, 0, done("haka"))
			elseif s == "haka" and far > -72 then set("kani"); waves("kani", { { "bakegani" }, { "bakegani", "funayurei" } }, 0, -61, 6, done("fune"))
			elseif s == "last" and far > 27 then since = 0; fight("umibozu", 0, 47)
			elseif (s == "boss" or s == "purge") and boss and not boss.dead then shine(boss, now, #spots > 1) end
			return false
		end
		return
	end

	---------------------------------------------------------------- 八章：同じ廊下・湯気の宿帳・三つの客間・二人の綴・鵺
	if n == 8 then
		local Yu = require(Shared.Yu) :: any
		local rng = Random.new()
		Chapter.keys = { "Clues", "Fork", "Sen", "Na" }
		Chapter.safe = { choba = true, rouka = true, yudono = true, kyaku = true, futari = true, you = true, name = true, last = true }
		local hold, thunder = 0, 0
		local function lamp() put("Way", Yu.next(get("Way") or "", rng:NextNumber())) end
		local function fresh() hold, thunder = 0, 0; put("Fork", 0); put("Way", "F"); put("Sen", ""); put("Kumori", false); put("Nise", 0); put("Na", 1); put("Hikari", 0); put("Kotoba", 0); (Mobs :: any).dryTo, (Mobs :: any).soft = 0, nil end
		fresh()
		local begin = Chapter.begin
		function Chapter.begin() fresh(); begin() end
		Chapter.mend = function(s: string)
			if s == "rouka" then lamp() elseif s == "yudono" then put("Sen", "") elseif s == "futari" then put("Nise", rng:NextInteger(1, 2)) end
		end
		-- 名寄せは三人分。一人ずつ、頁をめくる
		function Chapter.name(a: any): number
			local q = Story.notes[get("Na")]
			if Chapter.step ~= "name" or typeof(a) ~= "table" or not q then return -1 end
			local k = 0
			for i, e in q.note do if a[i] == e.ok then k += 1 end end
			if k == #q.note then
				cast("k8_na", get("Na"))
				if get("Na") >= #Story.notes then set("last"); move("oku0") else put("Na", get("Na") + 1) end
			end
			return k
		end
		local function bolt() -- 湯が光り、少し後に落ちる。畳の上なら、当たらない
			if thunder > clock() then return end
			thunder = clock() + Yu.THUNDER + 0.8
			put("Hikari", clock() + Yu.THUNDER)
			cast("k8_hikari")
		end
		function Chapter.look(what: string, x: number, y: number)
			local s = Chapter.step
			if s == "choba" and what == "okami" and near("okami", x, y) then got("okami")
			elseif s == "choba" and what == "yado" and near("yado", x, y) and has("okami") then
				Chapter.clue("yado")
				lamp()
				set("rouka")
				cast("warp", pt.tsuji[1], pt.tsuji[2] - 6, "rouka")
			elseif what == "oke" and (near("oke1", x, y) or near("oke2", x, y)) and clock() > ((Mobs :: any).dryTo or 0) then -- 湯桶を割ると、床が乾く
				(Mobs :: any).dryTo = clock() + 14
				cast("k8_oke")
			elseif s == "yudono" and what == "tekagami" and near("tekagami", x, y) then got("tekagami")
			elseif s == "yudono" and (what == "sen1" or what == "sen2") and near(what, x, y) then
				local i = string.sub(what, 4)
				if string.find(get("Sen"), i) then return end
				put("Sen", get("Sen") .. i)
				cast("k8_sen", tonumber(i))
				if #get("Sen") >= 2 then later(5, function() put("Kumori", true) end) end
			elseif s == "yudono" and what == "kagami" and near("kagami", x, y, 5) and get("Kumori") then
				Chapter.clue("kagami")
				set("tanuki")
				waves("tanuki", { { "bakedanuki" } }, pt.yudono[1], pt.yudono[2], 0, function() cast("k8_gomen"); done("kyaku", "kyaku0")() end)
			elseif s == "kyaku" and string.sub(what, 1, 5) == "wake:" and near("fuda", x, y, 5) then
				if clock() - last < 0.8 then return end
				last = clock()
				local k = Yu.sorted(string.sub(what, 6))
				if k < 0 then return end
				if k < #Yu.words then missed += 1 end
				cast("k8_wake", k, missed)
				if k < #Yu.words then return end
				Chapter.clue("wake")
				put("Nise", rng:NextInteger(1, 2))
				later(3.0, function() set("futari"); move("futari0") end)
			elseif s == "futari" and (what == "nise1" or what == "nise2") and near("futari", x, y, 6) then
				local ok = tonumber(string.sub(what, 5)) == get("Nise")
				if ok then Chapter.clue("nise") end
				;(Mobs :: any).soft = ok and 0.62 or nil
				cast("k8_nise", ok)
				set("kagami")
				waves("kagami", { { "ungaikyo" } }, pt.futari[1], pt.futari[2], 0, done("you", "you0"))
			elseif s == "you" and what == "you" and near("you", x, y) then
				Chapter.clue("you")
				cast("k8_you")
				later(1.0, function() calm(6.0, function() set("name") end) end)
			elseif s == "boss" and string.sub(what, 1, 3) == "na:" then
				local id = string.sub(what, 4)
				if not Yu.souls[id] or clock() - last < 1.4 then return end
				last = clock()
				local r = Mobs.call(id, hold > 1 and Yu.GRACE.many or Yu.GRACE.solo)
				if not r then return end
				cast("k8_yobu", id, r == "ok")
				if r ~= "ok" then missed += 1; bolt() end
			elseif s == "purge" and (what == "koto1" or what == "koto2") and get("Kotoba") == 0 then put("Kotoba", tonumber(string.sub(what, 5))) end
		end
		function Chapter.tick(spots: { { number } }, now: number): boolean
			local s = Chapter.step
			if s == "start" then
				for _, q in spots do if q[2] > pt.choba[2] - 2 then set("choba"); break end end
			elseif s == "rouka" and get("Wave") == 0 and now > hold and Chapter.quiet() then
				for _, q in spots do
					local g = pt.guchi -- 帳場へ戻された人は、奥の暗い口から、また廊下へ
					if math.abs(q[1] - g[1]) < 2.2 and math.abs(q[2] - g[2]) < 1.1 then hold = now + 1.6; cast("warp", pt.tsuji[1], pt.tsuji[2] - 6, "rouka"); break end
					local e = Yu.exit(pt.tsuji, q[1], q[2])
					if not e then continue end
					hold = now + 1.6
					local ok = e == get("Way")
					local k = ok and get("Fork") + 1 or 0
					if not ok then missed += 1 end
					put("Fork", k)
					if k >= Yu.TURNS then
						Chapter.clue("rouka")
						hold = 0
						set("yudono")
						cast("warp", pt.yudono0[1], pt.yudono0[2], "yudono")
						return false
					end
					lamp()
					cast("k8_michi", ok, k, missed)
					cast("warp", ok and pt.tsuji[1] or pt.choba[1], ok and pt.tsuji[2] - 6 or pt.choba[2], ok and "rouka" or "modoru")
					if ok then
						put("Wave", -1)
						calm(1.2, function() waves("rouka", { k == 1 and { "akaname" } or { "akaname", "akaname" } }, pt.tsuji[1], pt.tsuji[2] + 2, 3, function() heal(); put("Wave", 0) end) end)
					end
					break
				end
			elseif s == "last" then
				for _, q in spots do if q[2] > pt.oku[2] - 14 then hold = #spots; thunder = 0; fight("nue", pt.oku[1], pt.oku[2]); break end end
			elseif s == "boss" then
				hold = #spots
				local h = get("Hikari")
				if h > 0 and now >= h then
					put("Hikari", 0)
					for _, q in spots do if q[2] > pt.oku[2] - 20 and not Yu.dry((Stage.path :: any).shima, q[1], q[2]) and Chapter.hurt then Chapter.hurt(q[1], q[2], 14) end end
				end
			end
			return false
		end
		return
	end

	---------------------------------------------------------------- 序章「白い着物」：刀を拾う → 斬る → 溜め → 避ける → 見切る → 奥義 → 白紙の提灯 → 祠
	if n == Stage.jo then
		local HI = Stage.data
		local hx, hy = pt.hiro[1], pt.hiro[2]
		local yukkuri = table.clone(Chapter.level) -- 合図を待つ間だけ、敵の動きをゆっくりにする
		yukkuri.speed, yukkuri.pace = 0.5, 0.45
		local did: { [string]: number }, again = {}, 0
		Chapter.safe, Chapter.keys = {}, {}
		local function yuru(on: boolean) Mobs.level = on and yukkuri or Chapter.level; put("Yuru", on) end
		local function fresh() did, again = {}, 0; yuru(false); put("Wave", 0); put("Ki", false); (Mobs :: any).nagi = true end -- nagi: 避け方を教えるまで、敵は打ってこない
		fresh()
		local begin = Chapter.begin
		function Chapter.begin() fresh(); begin() end
		function Chapter.purged() end
		local teki: any = nil
		function Chapter.did(what: string)
			if what == "dodge" and Chapter.step == "yoke" and not (teki and teki.attacking) then return end -- 敵の動きに合わせた時だけ
			if what == "ougi" and Mobs.count == 0 then return end -- 敵の出る前に放ったら、もう一度満たす
			did[what] = (did[what] or 0) + 1
		end
		local mure, tame, keiko
		local function matsu(what: string, sec: number): boolean -- 一度できるか、時が過ぎるまで待つ。章が変わったら false
			local id, t = Chapter.run, clock() + sec
			repeat task.wait(0.1) if Chapter.run ~= id then return false end until did[what] or clock() > t
			cast("jo_dekita", what, did[what] ~= nil)
			return true
		end
		function tame(list: { string })
			waves("tame", { list }, hx, hy, 4, function()
				if not did.heavy and again < 2 then again += 1; cast("jo_mou", "heavy"); tame({ "gaki" }) return end -- まだなら、もう一体だけ
				again = 0
				heal()
				set("yoke")
				calm(1.4, keiko)
			end)
		end
		function keiko() -- 倒れない一体を相手に、避ける → 見切る。できなくても、二十五秒で先へ
			local id = Chapter.run
			yuru(true)
			cast("mob", Stage.at(hx, hy), "gaki")
			teki = Mobs.spawn("gaki", hx, hy)
			teki.keiko = true
			;(Mobs :: any).nagi = false
			for _, q in { { "yoke", "dodge" }, { "mikiri", "parry" } } do
				if Chapter.step ~= q[1] then set(q[1]) end
				did[q[2]] = nil
				if not matsu(q[2], 25) then return end
			end
			teki.keiko = false
			yuru(false)
			task.wait(0.6) -- 見切れば、それで決着。斬り倒さなくても、次へ進む
			if Chapter.run ~= id then return end
			Mobs.damage(teki.uid, 99999)
			repeat task.wait(0.1) if Chapter.run ~= id then return end until Mobs.count == 0
			heal()
			Chapter.kizu() -- 傷を負わせて、水を飲ませる
			did.drink = nil
			set("mizu")
			if not matsu("drink", 25) then return end
			heal()
			put("Ki", true)
			Chapter.michiru(true) -- 案内が出る時には、もう満ちている
			set("mure")
			calm(0.8, mure)
		end
		function mure() -- 五体に囲まれる。気は、放つまで何度でも満ちる
			local l = { "gaki", "gaki", "gaki", "gaki", "gaki" }
			waves("mure", { l }, hx, hy, 7, function()
				if not did.ougi and again < 1 then again += 1; cast("jo_mou", "ougi"); mure() return end
				heal()
				put("Wave", 0)
				set("hi")
			end)
		end
		function Chapter.look(what: string, x: number, y: number)
			local s = Chapter.step
			if s == "start" and what == "katana" and near("katana", x, y) then
				set("kakeru")
				task.spawn(function()
					if not matsu("kake", 25) then return end
					set("kiru")
					waves("kiru", { { "gaki" } }, hx, hy - 3, 0, function() heal(); set("tame"); calm(1.0, function() tame({ "gaki", "gaki" }) end) end)
				end)
			elseif s == "kakeru" and what == "kake" then did.kake = 1
			elseif s == "hi" and string.match(what, "^hi%d$") and near(what, x, y) then
				local i = tonumber(string.sub(what, 3)) :: number
				if clock() - last < 0.6 then return end
				last = clock()
				cast("jo_hi", i, i == HI.shiro)
				if i == HI.shiro then Chapter.clue("hi"); set("hokora") end
			end
		end
		function Chapter.tick(spots: { { number } }, _now: number): boolean
			local s = Chapter.step
			if s == "mure" and not did.ougi then Chapter.michiru()
			elseif not get("Ki") then Chapter.karani() -- 奥義を教えるまでは、気を溜めない
			elseif s == "hokora" then
				for _, q in spots do if q[2] > pt.owari[2] then set("taoreru"); later(5.2, function() -- 移れなかった時は、移れるまで繰り返す
					local id = Chapter.run
					repeat Chapter.jo(); task.wait(6) until Chapter.run ~= id
				end); break end end
			end
			return false
		end
		return
	end

	---------------------------------------------------------------- 陽子編一章「席のない教室」：無い席 → 四つ脚 → 写っていない人 → 下校の鐘 → 点呼 → 帰り道 → 江戸の霧
	if n == Stage.yo1 then
		local Kosha = require(Shared.Kosha) :: any
		local rng = Random.new()
		Chapter.keys = { "Clues" }
		Chapter.safe = { seki = true, deru = true, shitsu = true, shashin = true, hoso = true, last = true, ie = true, hokora = true, edo = true }
		local ring, calls, nextAt, said = 0, 0, 0, ""
		local function fresh() ring, calls, nextAt, said = 0, 0, 0, ""; put("Motsu", ""); put("Kane", 0); put("Yobu", ""); put("YobuAt", 0) end
		fresh()
		local begin = Chapter.begin
		function Chapter.begin() fresh(); begin() end
		Chapter.mend = function(s: string) if s == "hoso" then put("Kane", 0) end end
		Mobs.beaten = function(m: any) -- 祓いの一太刀は無い。頁がほどけて、静かになる
			if m ~= Chapter.boss then return end
			Chapter.fightSec = math.floor(clock() - Chapter.fightAt); Chapter.fightCs = math.floor((clock() - Chapter.fightAt) * 100)
			put("Yobu", "")
			set("shizu")
			later(2.6, function() Mobs.finish(m); cast("y1_shizu") end)
			later(8.5, function() heal(); calm(0.5, function() set("ie"); move("ie") end) end)
		end
		function Chapter.purged() end
		local function kane() -- 最後の一打から少し待って、数える
			local mine = ring
			later(Kosha.WAIT, function()
				if ring ~= mine or Chapter.step ~= "hoso" then return end
				local k = get("Kane")
				if k ~= Kosha.bells then missed += 1; put("Kane", 0); cast("y1_kane", 0, missed) return end
				Chapter.clue("kane")
				cast("y1_kane", -1)
				later(3.2, function() heal(); set("last"); move("kodo") end)
			end)
		end
		function Chapter.look(what: string, x: number, y: number)
			local s = Chapter.step
			if s == "start" and what == "geta" and near("start", x, y, 9) then got("geta")
			elseif s == "seki" and what == "to" and near("kyosi", x, y, 5) then move("rouka")
			elseif s == "seki" and what == "modoru" and near("rouka", x, y, 5) then move("kyosi")
			elseif s == "seki" and what == "hami" and near("hami", x, y) and get("Motsu") ~= "1" then put("Motsu", "1")
			elseif s == "seki" and string.match(what, "^seki%d$") and get("Motsu") == "1" then
				local i = tonumber(string.sub(what, 5)) :: number
				local q = Kosha.seats[i]
				if not q or (q[1] - x) ^ 2 + (q[2] - y) ^ 2 > 12 then return end
				put("Motsu", "")
				local ok = i == Kosha.seat
				if not ok then missed += 1; cast("y1_seki", false, missed) return end
				Chapter.clue("seki")
				set("deru")
				cast("y1_seki", true)
			elseif s == "deru" and what == "to" and near("kyosi", x, y, 5) then
				set("rouka")
				move("rouka")
				put("Wave", -1)
				waves("rouka", { { "yotsuashi" }, { "yotsuashi", "yotsuashi" } }, 0, -80, 1.6, done("shitsu"))
			elseif s == "shitsu" and what == "shitsu" and y > -66 then set("shashin"); move("shashin")
			elseif s == "shashin" and string.sub(what, 1, 5) == "utsu:" and near("kao", x, y, 6) then
				local r, i = Kosha.utsu(string.sub(what, 6))
				if not r or clock() - last < 0.8 then return end
				last = clock()
				local ok = Kosha.empty(r, i)
				if not ok then missed += 1 end
				cast("y1_utsu", ok, missed)
				if not ok then return end
				Chapter.clue("utsu")
				later(5.5, function() calm(0.6, function() if Chapter.step == "shashin" then
					set("kage")
					move("rouka")
					put("Wave", -1)
					waves("kage", { { "kageboshi" } }, 0, -82, 0, done("hoso", "hoso")) -- 廊下に、写真機が立っている
				end end) end)
			elseif s == "hoso" and (what == "koyomi" or what == "jikan") then got(what)
			elseif s == "hoso" and what == "kane" and near("kane", x, y, 5) and get("Wave") == 0 and not has("kane") then
				if clock() - last < 0.45 then return end
				last = clock()
				ring += 1
				put("Kane", get("Kane") + 1)
				cast("y1_kane", get("Kane"))
				if get("Kane") <= Kosha.bells then kane() return end
				missed += 1 -- 五つ目：まだ授業が続く。廊下の机が、起き上がる
				put("Wave", -1)
				later(1.6, function()
					put("Kane", 0)
					set("kane")
					move("rouka")
					waves("kane", { { "yotsuashi", "yotsuashi" } }, 0, -80, 1.6, done("hoso", "hoso"))
				end)
			elseif s == "boss" and what == "hai" then
				local name = get("Yobu")
				if name == "" or clock() > get("YobuAt") + Kosha.sec(name) + 0.4 then return end
				put("Yobu", "")
				nextAt = clock() + rng:NextNumber(10, 14)
				if Kosha.own(name) then -- 自分の名に、返事をしてしまった
					missed += 1
					cast("y1_hai", false, name)
					Mobs.yobu("hiku", 2.2)
					local bx, bz = Mobs.where(boss)
					cast("pull", Vector3.new(bx, 0, bz))
					if Chapter.hurt then Chapter.hurt(x, y, 16) end
				else
					cast("y1_hai", true, name)
					Mobs.yobu("kneel", C.foe.tenko.fall, true)
				end
			elseif s == "ie" and what == "haha" and near("haha", x, y) then
				Chapter.clue("haha")
				cast("y1_haha")
				later(1.0, function() calm(4.0, function() set("hokora") end) end)
			elseif s == "hokora" and what == "henji" and near("hokora", x, y, 5) then
				Chapter.clue("henji")
				cast("y1_henji")
				later(4.6, function() set("edo"); move("edo") end)
			elseif s == "edo" and what == "taore" and near("taore", x, y) then
				Chapter.clue("taore")
				set("hiku")
				cast("y1_na")
				later(1.0, function() calm(3.0, function() if Chapter.owari then Chapter.owari() end end) end)
			end
		end
		function Chapter.tick(spots: { { number } }, now: number): boolean
			local s = Chapter.step
			if s == "start" then
				for _, q in spots do if q[2] > -146.1 and math.abs(q[1]) < 1.6 then heal(); set("seki"); move("kyosi"); break end end
			elseif s == "last" then
				for _, q in spots do if q[2] > -196.5 then nextAt = 0; fight("tenko", pt.tenko[1], pt.tenko[2]); break end end
			elseif s == "boss" and boss then
				local name = get("Yobu")
				if name ~= "" then
					if now > get("YobuAt") + Kosha.sec(name) + 0.5 then put("Yobu", ""); cast("y1_kiku", Kosha.own(name), name); nextAt = now + rng:NextNumber(8, 12) end
				elseif nextAt == 0 then nextAt = now + 9 -- 現れて、一息ついてから
				elseif now > nextAt and Mobs.yobu("yobu", 3.0) then
					calls += 1
					said = Kosha.call(calls, boss.hp < boss.max * Kosha.LOW, said, rng:NextNumber(), rng:NextNumber())
					put("YobuAt", now)
					put("Yobu", said)
				end
			end
			return false
		end
		return
	end

	---------------------------------------------------------------- 陽子編三章
	if n == Stage.yo3 then
		local Kyoku = require(Shared.Kyoku) :: any
		local rng = Random.new()
		local function r01(): number return rng:NextNumber() * 0.9999 end
		Chapter.keys = { "Clues", "Fu", "Hyo", "Tome", "Kai" }
		Chapter.safe = { hikae = true, piano = true, last = true, kami = true, kaeri = true }
		local futa = math.huge -- 蓋が閉まって、立ち上がる時
		local since = {} :: { [any]: number? } -- その鍵に乗った時。数え終えたら nil
		local on, sing, heard = {} :: { [any]: number }, 0, false -- 乗っている鍵・唄の終わる時・曲が途切れたか
		local function fresh() put("Fu", Kyoku.kaku(r01)); put("Hyo", math.floor(r01() * 3) + 1); put("Tome", "000"); put("Do", false); put("Uta", 0); put("Kai", 0); put("Togire", false); put("UtaTo", 0); put("Kotae", 0); on, sing, heard = {}, 0, false end
		fresh()
		Chapter.mend = function(s: string)
			if s == "hikae" then put("Tome", "000"); put("Do", false) end
			if s == "kami" then put("Clues", (string.gsub(get("Clues"), ",?uta", ""))) end -- 読んだ直後に離れた人も、もう一度拾える
			futa = s == "last" and clock() + 4 or math.huge
			put("Uta", 0); put("Kai", 0); put("Togire", false); put("UtaTo", 0); put("Kotae", 0)
			on, sing, heard = {}, 0, false
		end
		local begin = Chapter.begin
		function Chapter.begin() fresh(); begin() end
		Mobs.beaten = function(m: any) -- 最後の一節の手前で、止まる
			if m ~= Chapter.boss then return end
			Chapter.fightSec = math.floor(clock() - Chapter.fightAt); Chapter.fightCs = math.floor((clock() - Chapter.fightAt) * 100)
			put("UtaTo", 0)
			set("kotae")
			cast("y3_tomaru")
		end
		function Chapter.purged() end
		function Chapter.look(what: string, x: number, y: number)
			local s = Chapter.step
			if s == "start" and what == "watatta" and y > Kyoku.SPAN[4] then -- 譜面の丸と同じ板だけを踏んで、渡りきった
				if clock() - last < 1.5 then return end
				last = clock()
				Chapter.clue("fu")
				set("rouka")
				move("rouka")
				put("Wave", -1)
				waves("rouka", { { "onpumushi", "onpumushi", "onpumushi" }, { "onpumushi", "onpumushi", "onpumushi", "onpumushi" }, { "yotsuashi", "onpumushi", "onpumushi", "onpumushi" } }, 0, -138, 1.6, done("hikae", "hikae"))
			elseif s == "hikae" and (what == "ban" or what == "tokei") and near(what, x, y, 5) then got(what)
			elseif s == "hikae" and string.match(what, "^hako[123]$") and near(what, x, y, 4) and not get("Do") then
				if clock() - last < 0.5 then return end
				last = clock()
				local i = tonumber(string.sub(what, 5)) :: number
				local t = get("Tome")
				t = string.sub(t, 1, i - 1) .. (string.sub(t, i, i) == "1" and "0" or "1") .. string.sub(t, i + 1)
				put("Tome", t)
				cast("y3_hako", i, string.sub(t, i, i) == "1")
				local k = Kyoku.nokori(t, get("Hyo"))
				if k < 0 then -- 盤と合わない箱だけが、残った
					missed += 1
					later(1.6, function() if Chapter.step == "hikae" and get("Tome") == t then put("Tome", "000"); cast("y3_chigau", missed) end end)
				elseif k > 0 then
					Chapter.clue("hyo")
					put("Do", true)
					cast("y3_hiraku")
					later(3.2, function() calm(0.4, function()
						if Chapter.step ~= "hikae" then return end
						heal()
						set("oomushi")
						put("Wave", -1)
						waves("oomushi", { { "onpuren", "onpuren", "onpuren", "onpuren", "onpuren", "onpuren", "onpuren" } }, 0, -99.6, 2.4, done("piano", "ongaku"))
					end) end)
				end
			elseif s == "piano" and what == "gakufu" and near("piano", x, y, 5) then got("gakufu")
			elseif s == "piano" and what == "hiita" and near("piano", x, y, 5) then -- へこみの深い順に、五つ弾いた
				Chapter.clue("kagi")
				set("last")
				cast("y3_futa")
				futa = clock() + 7.5
			elseif s == "kotae" and (what == "utau" or what == "tojiru") then
				if get("Kotae") ~= 0 then return end
				put("Kotae", what == "utau" and 1 or 2)
				cast("y3_kotae", what == "utau")
				local m = Chapter.boss
				later(what == "utau" and 7.5 or 2.4, function()
					if m then local bx, bz = Mobs.where(m); Chapter.at = Vector3.new(bx, Stage.y(bz), bz); Mobs.finish(m) end
				end)
				later(what == "utau" and 12.5 or 7.5, function() heal(); set("kami") end)
			elseif s == "kami" and what == "kami" and near("dan", x, y, 4) then
				Chapter.clue("uta")
				cast("y3_kami")
				later(1.0, function() calm(0.8, function() if Chapter.step == "kami" then set("kaeri"); move("rend") end end) end)
			elseif s == "kaeri" and what == "sho" and near("sho", x, y, 4) then
				set("hiku")
				cast("y3_denwa")
				later(1.0, function() calm(3.0, function() if Chapter.owari then Chapter.owari() end end) end)
			end
		end
		local function utau(m: any) -- 唄が流れた：夜鳴きの足が止まる
			local k = get("Kai")
			local sec = Kyoku.neru(k)
			if not Mobs.yobu("uta", sec, true) then return end
			sing = clock() + sec
			put("Kai", k + 1); put("Uta", 0); put("UtaTo", sing); put("Togire", false)
			cast("y3_uta", m.uid, sec)
		end
		local was = nil :: any
		function Chapter.tick(spots: { { number } }, _: number): boolean
			if Chapter.step == "last" and clock() > futa and Chapter.quiet() then futa = math.huge; heal(); fight("yopiano", pt.dan[1], pt.dan[2]) end
			if Chapter.step ~= "boss" then return false end
			local m = Chapter.boss
			if m ~= was then was = m; on, sing, heard = {}, 0, false end
			if not m or m.dead or m.over then return false end
			if not heard and m.hp < m.max * 0.5 then -- 半分で、曲を途中で止める
				heard = true
				m.rage = true
				m.o:SetAttribute("Rage", true)
				if clock() < sing then m.cut += 1; m.react = nil; m.open = 0; m.nextA = clock() + 0.9 end
				sing = 0
				put("UtaTo", 0); put("Togire", true); put("Kai", math.max(get("Kai"), 2)); put("Uta", Kyoku.TOGIRE)
				cast("y3_togire", m.uid)
			end
			if clock() < sing or clock() - Chapter.fightAt < 4 then return false end
			for i, q in spots do
				local k = 0
				for j = 1, 5 do local p = pt["kagi" .. j]; if (p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2 < Kyoku.R ^ 2 then k = j end end
				if k ~= (on[i] or 0) then on[i] = k; since[i] = clock() end
				if k == 0 or since[i] == nil then continue end
				local now = get("Uta")
				if now > 0 and Kyoku.JUN[now] == k then since[i] = nil continue end -- いま踏んだばかりの鍵
				local to, ok = Kyoku.susumu(now, k)
				if not ok and clock() - since[i] < Kyoku.TOMARU then continue end -- 走りぬけただけの鍵は、数えない
				since[i] = nil
				if not ok and get("Togire") then to = Kyoku.TOGIRE end -- 途切れた所より前へは、戻らない
				put("Uta", to)
				cast("y3_kagi", k, ok)
				if ok and to >= Kyoku.nagasa(get("Kai")) then utau(m); break end
			end
			return false
		end
		return
	end

	---------------------------------------------------------------- 陽子編二章
	if n == Stage.yo2 then
		local Dan13 = require(Shared.Dan13) :: any
		local rng = Random.new()
		Chapter.keys = { "Clues", "Kai", "Kaga" }
		Chapter.safe = { rouka = false, kagami = true, ban = true, last = true, ita = true, nagame = true }
		local function fresh() put("Kai", 0); put("Kaga", Dan13.kaga(rng:NextNumber())); put("Kotae", 0) end
		fresh()
		local begin = Chapter.begin
		function Chapter.begin() fresh(); begin() end
		Mobs.beaten = function(m: any) -- 「十二」で、止まる。一人、足りない
			if m ~= Chapter.boss then return end
			Chapter.fightSec = math.floor(clock() - Chapter.fightAt); Chapter.fightCs = math.floor((clock() - Chapter.fightAt) * 100)
			set("kotae")
			cast("y2_juni")
		end
		function Chapter.purged() end
		function Chapter.look(what: string, x: number, y: number)
			local s = Chapter.step
			if s == "start" and (what == "toban" or what == "zokin" or what == "kagami0") and near(what == "zokin" and "toban" or what, x, y, 5) then got(what)
			elseif s == "start" and what == "koeru" and y > Dan13.top - 0.4 and y < -190 then -- 一段を、またいで上りきった
				if clock() - last < 1.5 then return end
				last = clock()
				local k = get("Kai") + 1
				put("Kai", k)
				cast("y2_kai", k)
				if k < Dan13.kai then move("shita") return end
				Chapter.clue("dan")
				set("rouka")
				cast("warp", pt.rouka[1], pt.rouka[2] - 12.5, "rouka")
				put("Wave", -1)
				waves("rouka", { { "uwabaki", "uwabaki" }, { "uwabaki", "uwabaki", "yotsuashi" }, { "kageboshi", "uwabaki", "uwabaki" } }, 0, -166, 1.6, done("kagami", "kagami"))
			elseif s == "kagami" and what == "hari" and near("hari", x, y, 5) then got("hari")
			elseif s == "kagami" and string.match(what, "^kaga[123]$") and near(what, x, y, 4) then
				if clock() - last < 1.2 then return end
				last = clock()
				if tonumber(string.sub(what, 5)) ~= get("Kaga") then missed += 1; cast("y2_kaga", false, missed) return end
				Chapter.clue("kaga")
				cast("y2_kaga", true)
				later(2.4, function()
					heal()
					set("tobi")
					move("yoguto")
					put("Wave", -1)
					waves("tobi", { { "tobibako" } }, 0, -106, 0, done("ban", "banto"))
				end)
			elseif s == "ban" and what == "kugi" and near("ban", x, y, 5) then got("kugi") -- 空いた釘の下だけ、日に焼けていない
			elseif s == "ban" and what == "fuda" and near("ban", x, y, 5) then
				Chapter.clue("fuda")
				set("kaidan")
				cast("y2_fuda")
			elseif s == "kaidan" and what == "to" and near("to", x, y, 4) then heal(); set("last"); move("okujo")
			elseif s == "kotae" and (what == "jusan" or what == "kiru") then
				if get("Kotae") ~= 0 then return end
				put("Kotae", what == "jusan" and 1 or 2)
				cast("y2_kotae", what == "jusan")
				local m = Chapter.boss
				later(what == "jusan" and 3.4 or 1.2, function()
					if m then local bx, bz = Mobs.where(m); Chapter.at = Vector3.new(bx, Stage.y(bz), bz); Mobs.finish(m) end
				end)
				later(what == "jusan" and 8.5 or 6.3, function() heal(); set("ita") end)
			elseif s == "ita" and what == "ita" and near("dan", x, y, 4) then
				Chapter.clue("ita")
				cast("y2_ita")
				later(1.0, function() calm(0.6, function() if Chapter.step == "ita" then set("nagame") end end) end)
			elseif s == "nagame" and what == "nagame" and y > 269 then
				set("hiku")
				cast("y2_torii")
				later(1.0, function() calm(3.0, function() if Chapter.owari then Chapter.owari() end end) end)
			end
		end
		function Chapter.tick(spots: { { number } }, _: number): boolean
			if Chapter.step == "last" then
				for _, q in spots do if q[2] > 253.5 and q[2] < 290 then fight("dankazoe", pt.dan[1], pt.dan[2]); break end end
			end
			return false
		end
		return
	end

	---------------------------------------------------------------- 三章
	Chapter.safe = { loft = true, inside = true, wheel = true, boat = true, mud = true, smithy = true, low = true, bells = true, name = true, last = true }
	Chapter.mend = function(s: string)
		if s == "wheel" then put("Crank", 1); put("Water", "high") elseif s == "low" then put("Water", "mid") end
		put("WaterAt", clock() - 60)
	end
	local SONG = { "yanagi", "hashi", "ido", "yashiro" }
	local function pull(level: string, step: string, after: (() -> ())?)
		put("WaterAt", clock())
		put("Water", level)
		later(6, after or function() set(step) end)
	end
	function Chapter.look(what: string, x: number, y: number)
		local s = Chapter.step
		if s == "loft" and what == "boat" and near("boat", x, y) then
			set("inside")
			cast("warp", -69.4, -117.4, "boat")
		elseif s == "inside" and what == "form" and near("form", x, y) then got("form")
		elseif s == "inside" and what == "crank" and near("crank", x, y) and get("Crank") == 0 then put("Crank", 1)
		elseif s == "inside" and what == "window" and near("window", x, y) and get("Crank") == 1 and has("form") then
			set("wheel")
			cast("warp", 6.6, -116.6, "back")
		elseif s == "wheel" and what == "wheel1" and near("wheel1", x, y) and get("Crank") == 1 then
			put("Crank", 2)
			pull("mid", "", function() calm(0.8, function() set("wade"); waves("wade", { { "kappa" }, { "kappa", "kappa" } }, 0, -118, 6, done("boat")) end) end)
		elseif (s == "smithy") and (what == "anvil" or what == "drawing") and near(what == "anvil" and "anvil" or "forge", x, y) then
			got(what)
			if has("anvil") and has("drawing") then set("low") end
		elseif s == "low" and what == "wheel2" and near("wheel2", x, y) and get("Water") == "mid" then pull("low", "bells")
		elseif s == "bells" and string.sub(what, 1, 5) == "suzu_" and near(what, x, y) then
			if clock() - last < 0.9 or Mobs.count > 0 then return end
			last = clock()
			local k = string.sub(what, 6)
			local rung = get("Rung") == "" and {} or string.split(get("Rung"), ",")
			if SONG[#rung + 1] ~= k then
				missed += 1
				put("Rung", "")
				cast("suzu", k, false, missed)
				return
			end
			table.insert(rung, k)
			put("Rung", table.concat(rung, ","))
			cast("suzu", k, true, #rung)
			if #rung == 2 then calm(2.2, function() waves("ring", { { "kappa", "kappa" } }, 0, -62, 1.6, function() heal(); put("Wave", 0) end) end)
			elseif #rung >= 4 then Chapter.clue("song"); later(4.5, function() set("name") end) end
		elseif s == "last" and what == "well" and near("well", x, y) then
			set("down")
			cast("warp", 0, 118, "down")
			later(1.6, function() fight("ushioni", 0, 104) end)
		elseif s == "boss" and string.sub(what, 1, 4) == "pit_" and near(what, x, y, 4) then
			if clock() - last < 1.2 then return end
			last = clock()
			local k = string.sub(what, 5)
			local up = boss and boss.up
			local ok = SONG[get("Verse")] == k
			if up and ok then
				Mobs.drop()
				put("Verse", get("Verse") % 4 + 1)
			end
			cast("pit", k, up and ok, up == true)
		end
	end
	function Chapter.tick(spots: { { number } }, now: number): boolean
		local s, far = Chapter.step, -1e9
		for _, q in spots do if q[1] > -40 and q[2] < 60 then far = math.max(far, q[2]) end end
		if s == "start" and far > -126 then set("loft")
		elseif s == "boat" and far > -95 then set("gama"); waves("gama", { { "gama" } }, 0, -80, 0, done("mud"))
		elseif s == "mud" and get("Wave") == 0 and far > -58 then
			put("Wave", -1)
			waves("mud", { { "dorotabo", "dorotabo" }, { "dorotabo", "dorotabo", "dorotabo" } }, 0, -49, 7.5, done("smithy"))
		end
		return false
	end
end

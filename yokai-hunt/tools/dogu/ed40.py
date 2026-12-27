import os; exec(open(os.environ['S']+'/e70.py').read())
ed('rbx/src/server/Quest.luau',("""	---------------------------------------------------------------- 三章
""","""	---------------------------------------------------------------- 五章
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
				calm(k == 1 and 7.0 or 5.5, function() fight("honeonna", 0, 106) end)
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

	---------------------------------------------------------------- 三章
"""))
ed('rbx/src/shared/Stage.luau',("last = { 0, 85 }, boss = { 0, 90 }, purge = { 0, 90 },","last = { 0, 85 }, down = { 0, 88 }, boss = { 0, 90 }, purge = { 0, 90 },"))
ed('rbx/src/server/Mobs.luau',
("-- 弟子の人形を、天井から下ろす","""-- 骨女の打掛：翻すと、姿が消える。雪に残る足あとと、爪弾く音だけが、居場所を告げる
local function veil(m: any)
	start(m, "veil")
	if not wait(m, 1.4) then return end
	m.veil = clock() + F.honeonna.sec * (m.rage and 0.8 or 1)
	m.veiled = clock() + 0.5 -- 翻しているあいだの太刀では、まだ暴けない
	m.o:SetAttribute("Veil", true)
	cast("veil", m.uid)
	local turn = rng:NextNumber() < 0.5 and 1 or -1
	local r = m.def.area
	while m.veil and clock() < m.veil do -- 人のまわりを、大きく巡る
		if m.dead or m.over then return end
		local q, dist, yaw = nearest(m)
		if not q then break end
		local x, z = where(m)
		if math.sqrt((-x / M - r[1]) ^ 2 + (z / M - r[2]) ^ 2) > r[3] - 1.6 then yaw = Rules.yawTo(-r[1] * M - x, r[2] * M - z); turn = -turn else yaw += turn * (dist > 6.5 and 0.7 or dist < 4 and 2.0 or 1.45) end
		start(m, "walk", { yaw1 = yaw, lock = 0.3, v = F.honeonna.v, dur = 0.55, s = 1.25 })
		if not wait(m, 0.5) then return end
	end
	if not m.veil or m.dead or m.over then return end
	m.veil = nil -- 見つけられなかった：背後から、姿を現して斬る
	m.o:SetAttribute("Veil", false)
	cast("ambush", m.uid)
	attack(m, 5)
	m.landed = clock()
end
-- 見えない相手を斬った：打掛が裂け、長く隙ができる
local function unveil(m: any)
	m.veil = nil
	m.o:SetAttribute("Veil", false)
	m.cut += 1
	m.attacking = false
	m.react = { "kneel", F.honeonna.fall, 0.62 }
	m.open = clock() + F.honeonna.fall
	m.landed = clock() + F.honeonna.fall
	post(m, -F.posture)
	cast("bare", m.uid)
end
-- 弟子の人形を、天井から下ろす"""),
("	if m.trick and not m.up then reveal(m) end\n","	if m.trick and not m.up then reveal(m) end\n	if m.veil and clock() > m.veiled then unveil(m) end\n"),
("		local can, sum = {}, 0\n","		if m.kind == \"honeonna\" and m.hp < m.max * 0.85 and clock() - m.landed > F.honeonna.every * (m.hid and 1 or 0.3) then m.hid = true; veil(m) continue end\n		local can, sum = {}, 0\n"),
("	if m.hp <= 0 and m.def.boss then -- 大物は、膝をついて、祓われるのを待つ\n		m.over = true\n","	if m.hp <= 0 and m.def.boss then -- 大物は、膝をついて、祓われるのを待つ\n		m.over = true\n		if m.veil then m.veil = nil; m.o:SetAttribute(\"Veil\", false) end\n"))

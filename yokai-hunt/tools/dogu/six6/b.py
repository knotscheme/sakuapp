exec(open('/tmp/claude-0/s/610201669388/scratchpad/six6/a.py').read().split("r=F('rbx/src/shared/Stage.luau')")[0])
r=F('tools/stage6.py'); r('PT.update(start=(0, SATO-21)','PT.update(seki=(2.6, -128.6), dochou=(1.7, 98.4), start=(0, SATO-21)'); r.save()
r=F('rbx/src/shared/Stage6.luau'); r('pt = {\nstart = { 0, -231 },','pt = {\nseki = { 2.6, -128.6 },\ndochou = { 1.7, 98.4 },\nstart = { 0, -231 },'); r.save()
r=F('rbx/src/server/Quest.luau')
r('''	---------------------------------------------------------------- 三章
	Chapter.safe =''','''	---------------------------------------------------------------- 六章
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

	---------------------------------------------------------------- 三章
	Chapter.safe =''')
r.save()
r=F('rbx/src/server/Mobs.luau')
r('''-- 弟子の人形を、天井から下ろす''','''-- がしゃどくろの闇：吠え声で、穴の灯りが、みな消える。動いた者の所へ、骨の手が落ちる。誰も動かなければ、骨は、手探りのまま崩れる
local function hush(m: any)
	local f = F.gashadokuro
	start(m, "roar")
	if not wait(m, 2.0) then return end
	holder:SetAttribute("Hush", clock() + f.warn + f.sec)
	cast("k6_hush", m.uid)
	if not wait(m, 0.5) then holder:SetAttribute("Hush", 0) return end
	start(m, "idle")
	local was: { [BasePart]: Vector3 } = {}
	local go, over = clock() + f.warn - 0.5, clock() + f.warn - 0.5 + f.sec
	local ok = true
	while clock() < over and ok do
		if m.dead or m.over then holder:SetAttribute("Hush", 0) return end
		if m.react or m.cut ~= m.quiet then ok = false; break end
		if clock() > go then
			for _, t in targets() do
				local p = was[t]
				if not p then was[t] = t.Position elseif ((t.Position - p) * Vector3.new(1, 0, 1)).Magnitude > f.move * M then ok = false; break end
			end
		end
		task.wait(0.05)
	end
	holder:SetAttribute("Hush", 0)
	m.landed = clock()
	if m.dead or m.over then return end
	if not ok then
		cast("k6_moved", m.uid)
		if not m.react then attack(m, 5) end
		return
	end
	m.cut += 1
	m.attacking = false
	m.react = { "kneel", f.fall, 0.70 }
	m.open = clock() + f.fall
	m.landed = clock() + f.fall
	post(m, -F.posture)
	cast("k6_still", m.uid)
end
-- 弟子の人形を、天井から下ろす''')
r('elseif d.born then start(m, d.born); wait(m, 2.0) else','elseif d.born then start(m, d.born); wait(m, d.bornSec or 2.0) else')
r('''m.hid = true; veil(m) continue end
''','''m.hid = true; veil(m) continue end
		if m.kind == "gashadokuro" and m.hp < m.max * 0.85 and clock() - m.landed > F.gashadokuro.every * (m.hid and 1 or 0.3) then m.hid = true; m.quiet = m.cut; hush(m) continue end
''')
r.save()
r=F('rbx/src/server/Main.server.luau')
r('''	show(p, h)
	Fx:FireAllClients("hurt", p, dmg, kind)
end
''','''	show(p, h)
	Fx:FireAllClients("hurt", p, dmg, kind)
end
Chapter.hurt = function(x: number, y: number, dmg: number) -- 仕掛けの傷：その所に立っている人へ
	for p, h in hunters do
		local r = rootOf(p)
		if r and h.ready and (-r.Position.X / M - x) ^ 2 + (r.Position.Z / M - y) ^ 2 < 0.5 then hurt(p, dmg, "hit") end
	end
end
'''); r.save()
r=F('rbx/src/client/Main.client.luau')
r('Hud.title(Stage.soul[Stage.n], "忘れられていた名を、取り戻した", 4.5)','if Stage.n == 6 then Hud.title("名の無いまま", "それでも、忘れないと、決めた", 4.5) else Hud.title(Stage.soul[Stage.n], "忘れられていた名を、取り戻した", 4.5) end'); r.save()
r=F('rbx/src/client/Result.luau'); r('(Stage.soul[Stage.n] ~= "" and','(Stage.n == 6 and "、祓い了。その名は、もう、誰も知らない" or Stage.soul[Stage.n] ~= "" and'); r.save()
r=F('rbx/src/client/Note.luau')
r('''function Note.close() gui.Enabled, Hud.note = false, false end''','''function Note.close() gui.Enabled, Hud.note = false, false end
local function shutNote() -- 六章：名は、どこにも残っていない。三つとも白いまま閉じると、それが答えになる
	local blank = require(Shared.Stage).n == 6 and Hud.note and State:GetAttribute("Step") == "name" and answer[1] + answer[2] + answer[3] == 0
	Note.close()
	if blank and table.find(string.split(State:GetAttribute("Clues") or "", ","), "dochou") and os.clock() - sent > 1 then sent = os.clock(); Act:FireServer("name", { 0, 0, 0 }) end
end
Note.shut = shutNote
shut.Activated:Connect(shutNote)''')
r('''shut.Activated:Connect(function() Note.close() end)
''','')
r('told:set(n == 0 and','told:set(Room.blank and "墨が、紙に染みて、消えた。\\n……ここに、書ける名は、ない" or n == 0 and')
r('''	Fx.sound("rustle", nil, 0.6, 1.2)
	open = nil
''','''	if Room.blank and answer[open] == i and picked == i then answer[open] = 0 end -- もう一度押すと、欄を白く戻す
	picked = answer[open]
	Fx.sound("rustle", nil, 0.6, 1.2)
	open = nil
''')
r('local sent = 0\n','local sent, picked = 0, 0\n')
r.save()

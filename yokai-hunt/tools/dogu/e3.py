exec(open('/tmp/claude-0/s/610201669388/scratchpad/e1.py').read().split("ed('shared/Stage")[0])
ed('server/Main.server.luau',
("Save.win(p, Stage.ids[Stage.n] .. (i","Save.win(p, Stage.key(Stage.n) .. (i"),
("Travel.home(back, Stage.ids[Stage.n])","Travel.home(back, Stage.key(Stage.n))"),
("Vector3.new(r.Position.X - mx, 0, r.Position.Z - mz).Magnitude > (5 + m.def.body) * M or (pos - r.Position).Magnitude > (5 + m.def.body) * M","Vector3.new(r.Position.X - mx, 0, r.Position.Z - mz).Magnitude > (5 + (m.def.reach or m.def.body)) * M or (pos - r.Position).Magnitude > (5 + m.def.body) * M"),
)
ed('server/Quest.luau',
("	---------------------------------------------------------------- 四章\n","""	---------------------------------------------------------------- 催しの討伐：参道を上り、頂へ踏み入ると始まる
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
"""),)
ed('server/World.luau',
('kitsune = "tailfox" }','kitsune = "tailfox", shishi = "shishihead" }'),
("	local need = table.clone(who)\n	for id in Swords","	if chapter == Stage.raid and not town then table.insert(who, \"shishi\") end\n	local need = table.clone(who)\n	for id in Swords"),
)
ed('server/Village.luau',
("local C, V, Stage = require(Shared.Config), require(Shared.Village), require(Shared.Stage)","local C, V, Stage, Raid = require(Shared.Config), require(Shared.Village) :: any, require(Shared.Stage), require(Shared.Raid)"),
("if rec and folk[p] and table.find(Stage.ids, rec.ch) then","if rec and folk[p] and known(rec.ch) then"),
('if typeof(w) == "string" and table.find(Stage.ids, w) then','if typeof(w) == "string" and known(w) then'),
("	local function join(p: Player)\n","	local RAID = Stage.key(Stage.raid) -- 催しの討伐も、章と同じ門出の仕組みを通る\n	local function known(ch: any): boolean return ch == RAID or table.find(Stage.ids, ch) ~= nil end\n	local function join(p: Player)\n"),
("	local function toGate(p: Player): number\n		local r = rootOf(p)\n		return r and (Vector3.new(r.Position.X, 0, r.Position.Z) - World.at(V.gate[1], V.gate[2], 0)).Magnitude / M or 1e9\n	end\n",
"""	local function toGate(p: Player, ch: string?): number -- 門までの遠さ。討伐へは、祭り場の大鳥居からも発てる
		local r = rootOf(p)
		if not r then return 1e9 end
		local q = Vector3.new(r.Position.X, 0, r.Position.Z)
		local d = (q - World.at(V.gate[1], V.gate[2], 0)).Magnitude / M
		return ch == RAID and math.min(d, (q - World.at(V.raid.gate[1], V.raid.gate[2], 0)).Magnitude / M) or d
	end
	local function top(ch: string): number return ch == RAID and Raid.party or C.village.party end -- 一緒に行ける人数
"""),
("	local function open(p: Player, ch: string): boolean return","	local function open(p: Player, ch: string): boolean\n		if ch == RAID then return Raid.open(workspace:GetServerTimeNow()) and (p:GetAttribute(\"Admin\") == true or Raid.may(p:GetAttribute(\"Cleared\"))) end\n		return"),
('p:GetAttribute("Cleared"), p:GetAttribute("Admin")) end\n	local function leave','p:GetAttribute("Cleared"), p:GetAttribute("Admin"))\n	end\n	local function leave'),
('typeof(id) == "string" and table.find(Stage.ids, id) and id or','typeof(id) == "string" and known(id) and id or'),
("if toGate(p) > C.village.near or not open(p, ch)","if toGate(p, ch) > C.village.near or not open(p, ch)"),
("				if mine or toGate(p) > C.village.near then return end\n				for _, q in rooms do\n					if q.id ~= id then continue end\n","				if mine then return end\n				for _, q in rooms do\n					if q.id ~= id then continue end\n					if toGate(p, q.ch) > C.village.near then return end\n"),
("#q.list >= C.village.party","#q.list >= top(q.ch)"),
('tell(p, "その章へは、前の章を終えてから")','tell(p, q.ch == RAID and "討伐へは、第一章を終えてから" or "その章へは、前の章を終えてから")'),
)
ed('shared/Forge.luau',
("	kinuito = {","	kinuito = {") if False else ("kumihimo = { name = \"紅白の組紐\", icon = 60","kumihimo = { name = \"紅白の組紐\", icon = 60"),
('ashi = { name = "絡新婦の脚", from = "絡新婦", icon = 55 },\n','ashi = { name = "絡新婦の脚", from = "絡新婦", icon = 55 },\n	-- 催しの討伐だけの品（items6）\n	kinba = { name = "獅子の金歯", from = "大獅子", icon = 76 }, karakusa = { name = "唐草の布", from = "大獅子", icon = 77 }, hatsuhi = { name = "初日の欠片", from = "大獅子", icon = 78 },\n'),
('"kinuito", "ashi" }\nF.drops','"kinuito", "ashi", "kinba", "karakusa", "hatsuhi" }\nF.drops'),
('jorogumo = { kinuito = 3, ashi = 1, tama = 8 } }','jorogumo = { kinuito = 3, ashi = 1, tama = 8 },\n	shishi = { kinba = 2, karakusa = 3, hatsuhi = 1, tama = 8 } }'),
('{ "items", "items2", "items3", "items4" }','{ "items", "items2", "items3", "items4", "items5", "items6" }'),
)
ed('client/Main.client.luau',
('Result.first = not table.find(string.split(me:GetAttribute("Cleared") or "", ","), Stage.ids[Stage.n])','Result.first = Stage.n ~= Stage.raid and not table.find(string.split(me:GetAttribute("Cleared") or "", ","), Stage.ids[Stage.n])'),
)

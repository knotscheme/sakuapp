exec(open('/tmp/claude-0/s/610201669388/scratchpad/e1.py').read().split("ed('shared/Stage")[0])
ed('client/Depart.luau',
("local count = math.min(#Stage.ids, Stage.last)\nfor n = 1, count do","local count = math.min(#Stage.ids, Stage.last)\nlocal ALL = {}\nfor n = 1, count do table.insert(ALL, n) end\ntable.insert(ALL, Stage.raid) -- 催しの討伐は、祭り場の門から開いた時だけ並ぶ\nfor _, n in ALL do"),
("Depart.close(); g(what, Stage.ids[Depart.chapter], Depart.level)","Depart.close(); g(what, Stage.key(Depart.chapter), Depart.level)"),
("	for i = count, 1, -1 do -- 新しい章を、上に\n		local k, can, on = tabs[i], open(i), i == n","	local raid = n == Stage.raid\n	for j = #ALL, 1, -1 do -- 新しい章を、上に\n		local i = ALL[j]\n		local k, can, on = tabs[i], raid and i == n or not raid and i ~= Stage.raid and open(i), i == n"),
("kind == Stage.boss[n], kind ~= Stage.boss[n] or seen(kind)","kind == Stage.boss[n], raid or kind ~= Stage.boss[n] or seen(kind)"),
("Stage.ids[n], i) and \"済\"","Stage.key(n), i) and \"済\""),
("function Depart.open(go: (string, string, number) -> ())","function Depart.open(go: (string, string, number) -> (), raid: number?)"),
("	Depart.chapter = n\n	draw()\n	gui","	Depart.chapter = raid or n\n	draw()\n	gui"),
)
ed('client/Meet.luau',
("local W, H, TOP = 690, 344, C.village.party\n","local W, H = 690, 344\nlocal function top(ch: string): number return Stage.of(ch) == Stage.raid and Raid.party or C.village.party end -- 催しの討伐は、八人まで\n"),
("require(Shared.Forge), require(Shared.Config)\n","require(Shared.Forge), require(Shared.Config)\nlocal Raid = require(Shared.Raid) :: any\n"),
("for i = 1, TOP do\n	local f =","for i = 1, math.max(C.village.party, Raid.party) do\n	local f ="),
("	cards[i] = q\nend\n","""	cards[i] = q
	-- 席の並べ方：四人までは縦長の札、八人の部屋は二段の横札
	local full = { seal.Size, seal.Position }
	function q.fit(small: boolean)
		if q.small == small then return end
		q.small = small
		f.Position, f.Size = small and at(94 + (i - 1) % 4 * 151, 38 + (i - 1) // 4 * 88) or at(94 + (i - 1) * 151, 38), small and at(143, 84) or at(143, 172)
		local s = small and at(44, 44) or at(62, 62)
		face.Size, ring.Size = s, s
		face.Position = small and UDim2.fromOffset(px(30), px(18)) or UDim2.new(0.5, 0, 0, px(14))
		ring.Position = face.Position
		n.Position, n.Size = small and at(56, 12) or at(6, 80), small and at(84, 18) or UDim2.new(1, -px(12), 0, px(18))
		n.TextSize = small and px(13) or px(15)
		arm.f.Position = small and at(98, 33) or UDim2.new(0.5, 0, 0, px(100))
		state.f.Position = small and at(98, 56) or UDim2.new(0.5, 0, 0, px(126))
		state.o.size = small and px(11) or px(14); state:draw()
		host.f.Position = small and at(5, 2) or at(9, 8)
		seal.Size, seal.Position = small and UDim2.fromOffset(full[1].X.Offset * 0.68, full[1].Y.Offset * 0.68) or full[1], small and at(116, 44) or full[2]
		q.out.o.Position, q.out.o.Size = small and at(74, 52) or at(44, 142), small and at(50, 24) or at(56, 28)
	end
end
"""),
("	local ready, host = 0, q.list[1] == me.UserId\n	for i, k in cards do\n","	local ready, host = 0, q.list[1] == me.UserId\n	local seats = top(q.ch)\n	for i, k in cards do\n		k.f.Visible = i <= seats\n		if i > seats then k.id = nil; continue end\n		k.fit(seats > 4)\n"),
("Position = UDim2.new(0.5, 0, 0, px(84)), Size = at(143, 170)","Position = UDim2.new(0.5, 0, 0, k.small and px(42) or px(84)), Size = at(143, 170)"),
('#q.list .. " / " .. TOP)','#q.list .. " / " .. top(q.ch))'),
("Ink.face(id, 38, { Position = at(300 + (k - 1) * 48, 9)","Ink.face(id, #q.list > 4 and 27 or 38, { Position = at(300 + (k - 1) * (#q.list > 4 and 29 or 48), #q.list > 4 and 14 or 9)"),
('local can = Stage.open(n, me:GetAttribute("Cleared"), me:GetAttribute("Admin"))','local can = n == Stage.raid and (Raid.may(me:GetAttribute("Cleared")) or me:GetAttribute("Admin") == true) or n ~= Stage.raid and Stage.open(n, me:GetAttribute("Cleared"), me:GetAttribute("Admin"))'),
("#q.list >= TOP","#q.list >= top(q.ch)"),
)
ed('client/Village.luau',
("	for _, l in Fest.look do table.insert(LOOK, l) end\n","""	for _, l in Fest.look do table.insert(LOOK, l) end
	function Fest.go() -- 祭り場の門：催しの討伐へ
		local function raid() Depart.open(send, Stage.raid) end
		if Meet.mine() then Meet.open() return end
		for _, q in Meet.rooms() do if Stage.of(q.ch) == Stage.raid then Meet.list(raid) return end end
		raid()
	end
"""),
('#mine.list .. " / " .. C.village.party, "支度','#mine.list .. " / " .. (Stage.of(mine.ch) == Stage.raid and 8 or C.village.party), "支度'),
)
ed('client/Main.client.luau',("#l < C.village.party - 1 then","#l < (Stage.n == Stage.raid and 8 or C.village.party) - 1 then"))
ed('client/Hud.luau',("		q.f.Visible = true\n		q.id = d.id","		q.f.Visible = true\n		q.f.Position = UDim2.new(0, 0, 0, px(64) + (i - 1) * (#list > 3 and 21 or 27))\n		q.id = d.id"),
("px(64) + Hud.mates * 27 + 4","px(64) + Hud.mates * (Hud.mates > 3 and 21 or 27) + 4"))
ed('client/Result.luau',("#mates >= 3 then","#mates >= 7 then"),("Position = at(0, H - #mates * 30)","Position = at(0, H - #mates * (#r.list > 4 and 26 or 30))"),("obi = true }","obi = true, kinba = true, hatsuhi = true }"))

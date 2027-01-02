import re
def ed(p,*rs):
    s=open(p).read()
    for a,b in rs:
        assert s.count(a)==1,(p,s.count(a),a[:90]); s=s.replace(a,b)
    open(p,'w').write(s)
ed('client/Waza.luau',("""	for i, q in { { 1, 1, 0 }, { 0.72, 0.62, 0.42 }, { 0.46, 0.34, 0.72 } } do -- 三段に細くなる
		Fx.spire(p + (Vector3.yAxis + lean * (0.45 + q[3] * 0.55)) * h * q[3], (Vector3.yAxis + lean * (0.4 + q[3] * 1.1)).Unit, w * q[1], h * 0.62 * (0.7 + 0.3 * q[1]), sec, (i - 1) * 0.022)
	end
""","	Fx.claw(p, lean, h, w, sec)\n"),
("-- p: 根元, lean: 傾く向き, h: 高さ, w: 太さ。先は細い岩。せり上がって、しばらく立ち、沈む","-- p: 根元, lean: 傾く向き, h: 高さ, w: 太さの割合。せり上がって、しばらく立ち、沈む"),
("Fx.geyser(p, 0.35 + w * 0.12, AMBER, SOIL)","Fx.geyser(p, 0.30 + h * 0.03, AMBER, SOIL)"),
("(1.15 + i % 3 * 0.35 + n * 0.05) * M, (0.40 + i % 2 * 0.10) * M, 0.75)","(1.25 + i % 3 * 0.38 + n * 0.05) * M, 1 + i % 2 * 0.25, 0.75)"),
("(0.9 + i * 0.22) * M, 0.34 * M, 0.55)","(1.0 + i * 0.24) * M, 1.1, 0.55)"),
("4.6 * M, 0.95 * M, 1.5)","4.8 * M, 1.15, 1.5)"),("2.4 * M, 0.55 * M, 1.1)","2.6 * M, 1.2, 1.1)"))
ed('client/Fx.luau',("function Fx.ring(p: Vector3, r: number, sec: number)","""-- 岩の爪が一本、地から突き上がる。lean: 先の傾く向き（大きいほど倒れる）, h: 高さ(stud), k: 太さの割合
function Fx.claw(p: Vector3, lean: Vector3, h: number, k: number, sec: number)
	local o = bit("Claw") or bit("RockB") or Fx.spot(p)
	o.Anchored, o.CanCollide, o.CanQuery, o.CastShadow, o.Transparency = true, false, false, false, 0
	o.Size = Vector3.new(0.321 * k, 1, 0.545 * (0.5 + 0.5 * k)) * h
	local f = Vector3.new(lean.X, 0, lean.Z)
	local cf = CFrame.lookAt(p, p + (f.Magnitude > 0.01 and f.Unit or Vector3.new(0, 0, -1))) * CFrame.Angles(-math.min(0.9, f.Magnitude * 0.7), 0, 0) * CFrame.new(0, 0.38 * h, -0.07 * h)
	local low = cf * CFrame.new(0, -1.02 * h, 0)
	o.CFrame = low
	o.Parent = holder
	Tween:Create(o, TweenInfo.new(0.09, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = cf }):Play()
	task.delay(sec, function() if o.Parent then Tween:Create(o, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = low }):Play() end end)
	Debris:AddItem(o, sec + 0.5)
	Fx.dust(p, 0.5)
end
function Fx.ring(p: Vector3, r: number, sec: number)"""))
ed('server/World.luau',("	for id in Swords do table.insert(need, \"sw_\" .. id) end\n","	for id in Swords do table.insert(need, \"sw_\" .. id) end\n	table.insert(need, \"tsume\") -- 八握の、岩の爪\n"),
("	debris.Parent = models\n","""	for _, p in got.tsume and got.tsume:GetDescendants() or {} do
		if p:IsA("MeshPart") then local q = p:Clone(); skin(q, "tsume"); q.Name, q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = "Claw", true, false, false, false, false; q.Parent = debris; break end
	end
	debris.Parent = models
"""))
C='shared/Config.luau'
ed(C,('	hatsuhi = { name = "初日の出"','	wadachi = { name = "朧月夜行", at = { 0.38, 0.58, 0.78, 0.98, 1.18, 1.38, 2.75 }, dmg = 59, last = 380, free = 3.7, wide = 1.5 },\n	yatsuka = { name = "八握脛", at = { 0.44, 0.68, 0.92, 1.16, 1.40, 2.45 }, dmg = 66, last = 372, free = 3.5, wide = 1.5 },\n	hatsuhi = { name = "初日の出"'),
("tomoru = { 8, 7, 0, 33, 2.6, 1.2 }","tomoru = { 8, 7, 0, 33, 2.6, 1.2 }, wadachi = { 8, 7, 0, 36, 2.6, 0 }, jiware = { 8, 7, 0, 35, 2.6, 0 }"),
('	hatsuhi = { name = "連獅子"','	wadachi = { name = "送り車", sec = 10, dmg = 1.2, speed = 1.3, tsubaki = 2, hand = { 22, 5, 0.38 } },\n	yatsuka = { name = "土籠り", sec = 10, dmg = 1.25, speed = 1.2, tsubaki = 2, hand = { 25, 5, 0.38 } },\n	hatsuhi = { name = "連獅子"'),
("	hatsuhi = { { 28, 2,","	wadachi = { { 31, 3, 1.6, 0.31, 0.50, 0.57, 0.80, 1.85 }, { 31, 3, 1.6, 0.31, 0.50, 0.57, 0.80, 1.85 }, { 33, 3, 1.8, 0.41, 0.59, 0.66, 0.90, 2.0 }, { 60, 5, 3.1, 0.52, 0.72, 0.98, 1.14, 1.9, true } },\n	yatsuka = { { 40, 4, 2.0, 0.42, 0.60, 0.68, 0.92, 1.95 }, { 41, 4, 2.0, 0.40, 0.58, 0.68, 0.92, 1.95 }, { 71, 7, 3.6, 0.57, 0.76, 1.02, 1.20, 2.0, true } },\n	hatsuhi = { { 28, 2,"))
F='shared/Forge.luau'
ed(F,('	-- gift: 打つのではなく','''	yatsuka = { name = "八握", from = "土蜘蛛", atk = 122, post = 138, gain = 98, speed = 94, len = 0.72, main = "goke", line = "まつろわぬ者は、地の底で数を待つ。", trait = "斬った所の地が割れ、溜め斬りで岩の爪が一度に突き上がる", cost = { goke = 5, kiba = 2, tsuchi = 4, tama = 12 } },
	wadachi = { name = "轍", from = "朧車", atk = 124, post = 118, gain = 104, speed = 98, len = 0.78, main = "nagae", line = "帰り道だけが、燃えている。", trait = "斬った所に轍が残り、溜め斬りで火の車輪が駆け抜ける", cost = { nagae = 6, ya = 5, sudare = 2, tama = 16 } },
	-- gift: 打つのではなく'''),('"yonaki", "hataori", "hyoka", "yuibi",','"yonaki", "hataori", "yatsuka", "hyoka", "wadachi", "yuibi",'))
ed('shared/Buff.luau',('	pc = { "gain"','	yatsuka = { "post", "steady" },\n	wadachi = { "foot", "atk", "speed" },\n	pc = { "gain"'))
M='server/Main.server.luau'
ed(M,('''	local s, a = (C.slash :: any)[name], blade == "yuibi" and C.arts.tomoru or C.arts.tsubaki
	if not s or blade ~= "hyoka" and blade ~= "yuibi" then return end
''','''	local s, a = (C.slash :: any)[name], BUD[blade]
	if not s or not a then return end
'''),('local function camellia(','local BUD: { [string]: any } = { hyoka = C.arts.tsubaki, yuibi = C.arts.tomoru, wadachi = C.arts.wadachi, yatsuka = C.arts.jiware } -- 斬った所に残る物。椿・灯籠・轍・地割れ\nlocal function camellia('),
('		if blade == "yuibi" then -- 灯籠は、斬った相手へ飛び、灯りの数だけ体力が戻る','		if blade ~= "hyoka" then -- 灯籠は、斬った相手へ飛び、灯りの数だけ体力が戻る。車輪は轢き、岩の爪は突き上がる'),
('if not h.down then h.hp =','if a[6] > 0 and not h.down then h.hp ='),
('			if blade == "yuibi" then return end -- 灯籠は、静かに消える','			if blade ~= "hyoka" then return end -- 灯籠・轍・地割れは、静かに消える'))
ed('client/Main.client.luau',("Swing.scatter(l, c, a == me, d, d and actors[a] and function() return actors[a] and actors[a].puppet:at(\"Chest\").Position or d end)","Swing.scatter(l, c, a == me, d, d and actors[a] and function() return actors[a] and actors[a].puppet:at(\"Chest\").Position or d end, Forge.of(a).blade)"))
s=open('client/Swing.luau').read(); m=re.search(r'\nlocal Toro = .*',s).group(0)
ed('client/Swing.luau',(m,m+'\nlocal Waza = require(script.Parent:WaitForChild("Waza")) :: any'),
("	hana[key] = Fx.hana(d, 1.9","	if blade == \"wadachi\" then hana[key] = Waza.rut(d, C.arts.wadachi[2]); Fx.sound(\"wa_kizamu\", d, 0.5) return end -- 轍：地に、二筋の焼け跡\n	if blade == \"yatsuka\" then hana[key] = Waza.ware(d, C.arts.jiware[2]); Fx.sound(\"ji_naru\", d, 0.45, 1.2) return end -- 八握：地が割れる\n	hana[key] = Fx.hana(d, 1.9"),
("home: (() -> Vector3)?)\n	if to then","home: (() -> Vector3)?, blade: string?)\n	if to and (blade == \"wadachi\" or blade == \"yatsuka\") then -- 轍・八握：残した跡が、まとめて牙をむく\n		local l = {}\n		for _, k in keys do local h = hana[k]; hana[k] = nil; if h and h.on then table.insert(l, h) end end\n		if #l > 0 then (blade == \"wadachi\" and Waza.roll or Waza.thrust)(home and home() or to + Vector3.new(0, 0, 8), to, l, mine) end\n		return\n	end\n	if to then"),
('hataori = "ningyo",','hataori = "ningyo", yatsuka = "tsuchigumo", wadachi = "oboro",'))
s=open('client/Spirit.luau').read(); m=re.search(r'\nlocal Toro = .*',s).group(0)
ed('client/Spirit.luau',(m,m+'\nlocal Waza = require(script.Parent:WaitForChild("Waza")) :: any -- 轍の車輪と、八握の岩の爪'),
("	pc = { who = \"airobo\"","""	wadachi = { who = "oboro", n = 1, size = 0.80, idle = "idle", wake = { "roar", 0.4, 1.2 }, fill = { 96, 26, 12, 0.72 }, smoke = 4, hit = 0.38, tread = "tread", foot = { "walk", "run", 2.4, 7.5, 6, 1.8 }, -- 横に並んで走り、噛み、車輪で踏みつける
		home = function(_, _) return Vector3.new(-2.15, 0, 0.35) end, rise = Vector3.new(0, 0, 2.4), at = { { "bite", 0.96, 1.7, 0.9, 0.5 }, { "stomp", 1.14, 1.9, 0.7, 0.4 }, { "stomp", 1.14, 1.9, 1.2, 0.6 } } },
	yatsuka = { who = "tsuchigumo", n = 1, size = 0.72, idle = "idle", wake = { "erupt", 0.05, 1.2 }, fill = { 70, 42, 14, 0.62 }, smoke = 4, hit = 0.38, tread = "stab", foot = { "walk", "run", 2.2, 7, 5.5, 1.8 }, -- 地から現れ、噛み、脚で地を打つ
		home = function(_, _) return Vector3.new(-2.25, 0, 0.35) end, rise = Vector3.new(0, -1.2, 0.6), at = { { "bite", 0.75, 1.5, 0.9, 0.5 }, { "quake", 1.14, 1.9, 0.7, 0.4 }, { "quake", 1.14, 1.9, 1.1, 0.6 } } },
	pc = { who = "airobo\""""),
("		if d.beast and c and c.go then maul(","""		if d.tread and c and c.go and not c.arc and c.t > c.hit - (d.tread == "tread" and 0.16 or 0.02) then -- 轍：車輪が前へ転がり出る / 八握：岩の爪が前へ走る
			c.arc = true
			local to = cf * (Vector3.new(0, 1.1, -2.6) * M);
			(Waza :: any)[d.tread](Vector3.new(to.X, cf.Y + 0.1, to.Z), to, cf.LookVector, c.wide == true)
			Fx.sound("swing_heavy", s.spot, 0.7, 0.8)
			if mine then Fx.hit(c.wide and 1.5 or 1.0) end
		end
		if d.beast and c and c.go then maul("""),
('	pc = { "slash", 1.81','	wadachi = { "ram", 1.55, 2.4, "Face", 0, 98 }, -- 朧車が、横ざまに轢いて駆け抜ける\n	yatsuka = { "erupt", 0.74, 2.3, "Head", 0, 180 }, -- 地の底から跳ね上がって、のしかかる\n	pc = { "slash", 1.81'))
ed('client/Styles.luau',('-- 細い弧に、糸でつないだ灯りが並ぶ。','''-- 車輪の弧。輻が折れて燃え、斬った地に二筋の轍が残る
St.wadachi = {
	guard = "wadachi_guard", color = rgb(255, 176, 112), ink = rgb(26, 10, 8), core = rgb(255, 232, 196), hot = rgb(255, 104, 38), deep = rgb(112, 20, 8), life = 0.28, motes = "ember", tex = "fx_sl_wadachi",
	arc = { wadachi_1 = { 55, 6.8, 3.2, true, 0.34 }, wadachi_2 = { 50, 6.8, 3.2, false, 0.35 }, wadachi_3 = { 14, 7.6, 3.4, true, 0.44 }, wadachi_4 = { 80, 8.8, 4.2, true, 0.56 } }, heavy = { 14, 9.4, 3.4, false, 0.99 },
	swing = { "swing_wadachi", 0.85, 0.96 }, cut = { 1, 0.96 },
	ougi = { rise = 1.05, turn = 2.4, near = 2.5, clips = { { "wadachi_1", 0.38 }, { "wadachi_2", 0.39 }, { "wadachi_3", 0.49 } }, speed = 2.5, last = { "wadachi_4", 0.61, 0.85, 2.7 } },
}
-- 割れた岩の弧。琥珀のひびが走り、斬った地が裂ける
St.yatsuka = {
	guard = "yatsuka_guard", color = rgb(226, 176, 104), ink = rgb(16, 13, 11), core = rgb(255, 228, 164), hot = rgb(255, 164, 52), deep = rgb(84, 46, 12), life = 0.30, motes = "soot", tex = "fx_sl_yatsuka",
	arc = { yatsuka_1 = { -55, 6.8, 3.6, false, 0.44 }, yatsuka_2 = { -46, 6.8, 3.6, true, 0.42 }, yatsuka_3 = { 80, 8.8, 4.6, true, 0.61 } }, heavy = { 14, 9.4, 3.8, false, 0.99 },
	swing = { "swing_yatsuka", 0.9, 0.9 }, cut = { 1.05, 0.88 },
	ougi = { rise = 0.62, turn = 2.2, near = 2.4, clips = { { "yatsuka_1", 0.48 }, { "yatsuka_2", 0.46 } }, speed = 2.5, last = { "yatsuka_3", 0.65, 0.9, 2.5 } },
}
-- 細い弧に、糸でつないだ灯りが並ぶ。'''),("yuibi = 18, hatsuhi = 12","yuibi = 18, wadachi = 34, yatsuka = -62, hatsuhi = 12"))
ed('client/Sounds.luau',("	swing_yuibi = {",'''	swing_wadachi = { { swish, 0.68, 0.86, 1.0 }, { { 9119749641, 9119750029 }, 0.4, 0.7, 0.85 }, { { 9120833128, 9118639262 }, 0.22, 0.8, 0.95 } }, -- 風と、火の息と、軋む車軸
	swing_yatsuka = { { { 9119752176, 9119751240, 9119751891 }, 0.85, 0.7, 0.82 }, { dirt, 0.4, 0.7, 0.85 }, { { 9120728815, 9120729007, 9120729339 }, 0.35, 0.6, 0.7 } }, -- 重い風と、こぼれる土
	wa_kizamu = { { { 9119749641, 9119750029 }, 0.35, 1.3, 1.5 }, { dirt, 0.35, 0.9, 1.1 } }, -- 轍が焼き付く
	wa_hashiru = { { { 9119749641, 9119750029 }, 0.9, 0.6, 0.72 }, { { 9120833128, 9118639262 }, 0.5, 0.9, 1.1 }, { { 9120728815, 9120729007, 9120729339 }, 0.5, 0.7, 0.85 } }, -- 火の車輪が走る
	wa_ataru = { { boom, 0.6, 0.85, 1.0 }, { { 9119749641, 9119750029 }, 0.7, 0.8, 0.95 }, { { 9118582938, 9118583900 }, 0.45, 0.8, 0.95 } }, -- 轢く
	ji_naru = { { { 9118589219, 9118590664 }, 0.6, 0.7, 0.85 }, { { "crack" }, 0.4, 0.7, 0.85 }, { dirt, 0.5, 0.7, 0.9 } }, -- 地が鳴って割れる
	ji_wareru = { { { "slam" }, 0.7, 0.8, 0.95 }, { { 9118582938, 9118583900 }, 0.8, 0.7, 0.85 }, { { 9118586481, 9118586609 }, 0.6, 0.8, 0.95, 0.05 } }, -- 岩が突き上がる
	swing_yuibi = {'''))
s=open('client/Grand.luau').read(); m=re.search(r'\n(local [^\n]*Toro[^\n]*)',s).group(0)
ed('client/Grand.luau',(m,m+'\nlocal Waza = require(script.Parent:WaitForChild("Waza")) :: any'),
("		q.hana = nil\n		if q.big","		q.hana = nil\n		for _, h in q.ware or {} do h.stop() end\n		q.ware = nil\n		if q.big") if "		for _, h in q.hana or {} do h.stop() end\n		q.hana = nil\n		if q.big" in s else ("",""),
('	if q.blade == "hyoka" then -- 音の無い','''	if q.blade == "wadachi" and q.mid then -- 霞んだ夜に朧月が昇り、二つの火の車輪が巡って、輪の轍を焼き付ける
		to(0.3, -0.25, 0.20, -0.12, Color3.fromRGB(204, 188, 226), 0.35)
		local w, g = Waza.orbit(q.mid), Spirit.giant(q.blade, y)
		q.big = { stop = function() w.stop(); if g then g.stop() end end, rise = function(low: Vector3, yaw: number, left: number) w.shut(left); if g then g.rise(low, yaw, left) end end }
		return
	end
	if q.blade == "yatsuka" then q.ware = {}; to(0.3, -0.35, 0.26, -0.14, Color3.fromRGB(228, 200, 158), 0.25) end -- 土けむりの中で、足元が割れていく
	if q.blade == "hyoka" then -- 音の無い'''),
("	local dir = cam.RightVector * math.cos(a)","	if q.ware then table.insert(q.ware, Waza.split(q.mid, n)) end\n	local dir = cam.RightVector * math.cos(a)"),
("	yuibi = function(q, low, f)",'''	wadachi = function(q, low, f) -- 轢いた跡が十字に燃え、八つの車輪が、火を引いて駆け去る
		local side = f:Cross(Vector3.yAxis)
		for i, d in { f, side, (f + side).Unit, (f - side).Unit } do task.delay((i - 1) * 0.03, function() if not q.off then for k = -3, 3 do if k ~= 0 then Fx.geyser(low + d * k * 3.4, 1.15 - math.abs(k) * 0.16, i % 2 == 0 and q.y.hot or q.y.core, q.y.deep) end end end end) end
		for i = 0, 2 do Fx.hoop(low + Vector3.new(0, 0.4 + i * 0.7, 0), 2, 32 - i * 7, 0.8, 1.2 - i * 0.25, i == 1 and q.y.core or q.y.hot) end
		Fx.geyser(low, 1.8, q.y.core, q.y.hot); Fx.motes("ember", q.mid, Vector3.yAxis, 6); Fx.rocks(low, 10, 1.1)
		Fx.sound("wa_ataru", nil, 1, 0.7); Fx.sound("wa_hashiru", nil, 0.9, 0.8)
		Waza.boomRut(low, function() return q.off == true end)
	end,
	yatsuka = function(q, low, f) -- 八つの岩の脚が、まわりから立って閉じる
		for i = 0, 1 do Fx.hoop(low + Vector3.new(0, 0.4 + i * 0.8, 0), 2, 32 - i * 9, 0.8, 1.3 - i * 0.3, i == 1 and q.y.core or q.y.hot) end
		Fx.geyser(low, 1.7, q.y.hot, q.y.deep); Fx.rocks(low, 18, 1.4); Fx.motes("soot", low, Vector3.yAxis, 4)
		around(8, 11, function(d, i) task.delay(0.06 + i * 0.02, function() if not q.off then Fx.dust(low + d, 2); Fx.geyser(low + d, 0.7, q.y.hot, q.y.deep) end end) end)
		Fx.sound("ji_wareru", nil, 1, 0.65); Fx.sound("ji_naru", nil, 0.9, 0.6)
		Waza.boomWare(low, function() return q.off == true end)
	end,
	yuibi = function(q, low, f)'''))
T='client/Trial.luau'
ed(T,('hataori = "二体の糸繰り','yatsuka = "土蜘蛛が横に這い、岩の爪が太刀を追って突き上がる", wadachi = "朧車が横に並び、火の車輪が太刀を追って走る", hataori = "二体の糸繰り'),
('				if (cur.id == "hyoka" or cur.id == "yuibi") and n','				if BUD[cur.id] and n'),
('cur.id == "yuibi" and mid() or nil, function() return p:at("Chest").Position end)','cur.id ~= "hyoka" and mid() or nil, function() return p:at("Chest").Position end, cur.id)'),
('local COUNT = {','local BUD: { [string]: boolean } = { hyoka = true, yuibi = true, wadachi = true, yatsuka = true } -- 斬った所に、何かが残る刀\nlocal COUNT = {'))
s=open(T).read(); a='id == "hyoka" or id == "yuibi" or id == "pc"'; assert s.count(a)==2; open(T,'w').write(s.replace(a,'BUD[id] or id == "pc"'))
ed('../tests/run.luau',('id == "hatsuhi" or id == "hyoka")','id == "hatsuhi" or id == "hyoka" or id == "wadachi")'))
s=open('../tests/sim.luau').read(); a='"hataori", "hyoka", "yuibi", "kyubi", "hatsuhi", "pc"'; assert s.count(a)==2; open('../tests/sim.luau','w').write(s.replace(a,'"hataori", "yatsuka", "hyoka", "wadachi", "yuibi", "kyubi", "hatsuhi", "pc"'))

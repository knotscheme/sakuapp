exec(open('/tmp/claude-0/s/610201669388/scratchpad/e1.py').read().split("ed('shared/Stage")[0])
L=lambda f,a: next(l for l in open(f).read().split('\n') if a in l)
ed('shared/Config.luau',
 ('"千年狐", at', '"千年狐", at'),
 ("last = 372, free = 3.8, wide = 1.6 },", "last = 372, free = 3.8, wide = 1.6 },\n\thatsuhi = { name = \"初日の出\", at = { 0.34, 0.54, 0.86, 1.10, 1.30, 1.62, 2.75 }, dmg = 60, last = 378, free = 3.6, wide = 1.35 },"),
 ('fires = { 9, 170, 3 } }', 'fires = { 9, 170, 3 }, dawn = { 8, 30, 10 } }'),
 ('見切った時に灯る数\n', '見切った時に灯る数 / dawn: 刃にこもる熱の上限、放つ時の一つごとの傷、光の届き(m)\n'),
 ('fires = 2, hand = { 22, 5, 0.38 } },', 'fires = 2, hand = { 22, 5, 0.38 } },\n\thatsuhi = { name = "連獅子", sec = 10, dmg = 1.2, speed = 1.35, dawn = 2, hand = { 22, 5, 0.38 } },'),
 ('{ 55, 4, 3.0, 0.42, 0.62, 0.88, 1.04, 1.85, true } },\n', '{ 55, 4, 3.0, 0.42, 0.62, 0.88, 1.04, 1.85, true } },\n\thatsuhi = { { 28, 2, 1.5, 0.26, 0.46, 0.52, 0.74, 1.85 }, { 28, 2, 1.5, 0.28, 0.46, 0.54, 0.76, 1.85 }, { 31, 3, 1.7, 0.41, 0.59, 0.66, 0.88, 2.0 }, { 55, 4, 3.0, 0.49, 0.68, 0.90, 1.06, 1.9, true } },\n'))
ed('shared/Buff.luau',('"kyubi_heal" },\n}', '"kyubi_heal" },\n\thatsuhi = { "atk", "crit", "heal" },\n}'),('四章までの刀は二つまで、課金の刀は三つ','四章までの刀は二つまで、課金の刀と催しの刀は三つ'))
ed('shared/Forge.luau',
 ('九つで飛ぶ", cost = {} },', '九つで飛ぶ", cost = {}, how = "九尾の衣に付いてくる" },\n\thatsuhi = { name = "初日", from = "大獅子", outfit = "shogatsu", atk = 118, post = 104, gain = 112, speed = 106, len = 0.74, main = "karakusa", line = "明けない夜を、獅子が振りはらう。", trait = "斬るたび刃が熱を持ち、溜め斬りで光が走る", cost = {}, how = "正月の討伐でもらえる" },'),
 ('"hataori", "kyubi" }', '"hataori", "kyubi", "hatsuhi" }'))
ed('client/Gear.luau',('def.outfit and "九尾の衣に付いてくる"','def.how'))
ed('client/Trial.luau',
 ('(def.outfit and "九尾の衣に付いてくる刀　／　" or','(def.how and def.how .. "刀　／　" or'),
 ('狐火が倍の速さでともる",','狐火が倍の速さでともる", hatsuhi = "大獅子がたてがみを振り、熱が倍の速さでこもる",'),
 ('if id == "hataori" then table.insert(L','if id == "hataori" or id == "hatsuhi" then table.insert(L'),
 ('if id == "hataori" then chain() end','if id == "hataori" or id == "hatsuhi" then chain() end'),
 ('cur.pile, cur.fire, cur.weave = false, nil, nil, {}, 0, nil, nil, 0, 0','cur.pile, cur.fire, cur.weave, cur.heat = false, nil, nil, {}, 0, nil, nil, 0, 0, 0'),
 ('				if cur.id == "hataori" then\n','				if cur.id == "hatsuhi" then cur.heat = math.min(C.arts.dawn[1], (cur.heat or 0) + (cur.hot and 2 or 1)) end\n				if cur.id == "hataori" then\n'),
 ('			if (n == "heavy" or cur.hot and s.last) and (cur.weave or 0) > 0','			if (n == "heavy" or cur.hot and s.last) and (cur.heat or 0) > 0 then local k = cur.heat; cur.heat = 0; Swing.dawn(r.Position, r.CFrame.LookVector, k, true); later(0.14, function() knock(40 + k * 8, w); chaff(mid(), 2) end) end\n			if (n == "heavy" or cur.hot and s.last) and (cur.weave or 0) > 0'),
 ('	p:update(dt, feet)\n	Spirit','	if p.kami then p.kami.heat = cur.heat or 0 end\n	p:update(dt, feet)\n	Spirit'))
ed('client/Sounds.luau',('-- 風と、燃え立つ息と、小さな鈴\n','-- 風と、燃え立つ息と、小さな鈴\n	swing_hatsuhi = { { swish, 0.7, 0.86, 1.0 }, { cloth, 0.7, 0.8, 0.95 }, { { 9119749641, 9119750029 }, 0.3, 0.62, 0.74 }, { { "suzu" }, 0.07, 0.8, 0.9 } }, -- 風と、長い髪が払う音と、低い火の息\n'))
ed('client/Puppet.luau',
 ('if self.blaze then self.blaze:hide(away) end end','if self.blaze then self.blaze:hide(away) end; if self.kami then self.kami:hide(away) end end'),
 ('	if self.dangle then\n		self.dangle:step','	if self.kami and not away then self.kami:step(dt, self:at("Weapon"), self.index.Saya and self:at("Saya") or nil, root) end\n	if self.dangle then\n		self.dangle:step'),
 ('	if id == "kyubi" then self.blaze = Blaze.new(id, self.m) end','	if self.kami then self.kami:destroy(); self.kami = nil end\n	if id == "kyubi" then self.blaze = Blaze.new(id, self.m) elseif id == "hatsuhi" then self.kami = Kami.new(id, self.m) end'),
 ('if self.blaze then self.blaze:destroy() end; self.model:Destroy()','if self.blaze then self.blaze:destroy() end; if self.kami then self.kami:destroy() end; self.model:Destroy()'))
b=L('client/Puppet.luau','WaitForChild("Blaze")'); ed('client/Puppet.luau',(b+'\n',b+'\n'+b.replace('Blaze','Kami')+'\n'))
ed('client/Styles.luau',
 ('-- 奥義と無双の切り込みの、筆の傾き','''-- 長い白髪が、墨の筆のように弧を払う。熱がこもるほど、朱から金へ
St.hatsuhi = {
	guard = "hatsuhi_guard", color = rgb(255, 238, 222), ink = rgb(26, 8, 8), core = rgb(255, 250, 236), hot = rgb(255, 104, 48), deep = rgb(150, 24, 12), life = 0.28, motes = "ember", tex = "fx_sl_hatsuhi",
	arc = { hatsuhi_1 = { 55, 6.8, 3.2, true, 0.28 }, hatsuhi_2 = { 50, 6.6, 3.0, false, 0.30 }, hatsuhi_3 = { 14, 7.6, 3.4, true, 0.44 }, hatsuhi_4 = { 80, 8.6, 4.2, true, 0.51 } }, heavy = { 0, 10.5, 2.6, false, 0.99 },
	swing = { "swing_hatsuhi", 0.9, 1.0 }, cut = { 1.0, 0.98 },
	ougi = { rise = 1.45, turn = 2.2, near = 2.4, clips = { { "hatsuhi_1", 0.34 }, { "hatsuhi_2", 0.37 }, { "hatsuhi_3", 0.49 } }, speed = 2.4, last = { "hatsuhi_4", 0.57, 0.85, 2.6 } },
}
-- 奥義と無双の切り込みの、筆の傾き'''),('kyubi = -34 }','kyubi = -34, hatsuhi = 12 }'))
ed('client/Spirit.luau',
 ('} }\n}\nlocal TIP' if False else '}\nlocal TIP','''	hatsuhi = { who = "shishi", n = 1, size = 3.6, beast = true, lion = true, aim = 0.80, idle = "idle", wake = { "roar", 0.5, 1.5 }, fill = { 255, 150, 84, 0.88 }, smoke = 4, alpha = 0.96, hit = 0.38, foot = { "walk", "run", 4, 10, 10, 5.4 }, -- 横に控え、噛む・前足・たてがみで打つ
		home = function(_, _) return Vector3.new(-3.5, 0, 0.4) end, rise = Vector3.new(0, 0, 2.2), at = { { "claw", 1.02, 1.8, 0, 0 }, { "bite", 1.01, 1.8, 0, 0 }, { "whirl", 1.35, 1.9, 0, 0 } } },
}
local TIP'''),
 ('local function maul(s: any, c: any, cf: CFrame, y: any, mine: boolean)\n	local k, z = c.m[1], s.def.size\n','''local function maul(s: any, c: any, cf: CFrame, y: any, mine: boolean)
	local k, z = c.m[1], s.def.size
	if s.def.lion then return mane(s, c, cf, y, mine) end
'''),
 ('-- 九尾の一撃：爪は','''-- 大獅子の一撃：牙は閉じる火花、爪は地を裂き、たてがみは白い髪の弧が三度めぐる
local function mane(s: any, c: any, cf: CFrame, y: any, mine: boolean)
	local k = c.m[1]
	local to = cf * (Vector3.new(0, 1.1, -2.6) * M)
	local low = Vector3.new(to.X, cf.Y + 0.1, to.Z)
	local face = CFrame.lookAt(to, to + cf.LookVector)
	if not c.cry and c.t > c.hit - 0.30 then
		c.cry = true
		Fx.sound("swing_heavy", s.spot, 0.9, 0.6)
		if k == "whirl" then Fx.sound("roar_shishi", s.spot, 0.45, 1.25) end
	end
	if c.arc or c.t < c.hit - 0.07 then return end
	c.arc = true
	if k == "whirl" then
		for i = 0, 2 do task.delay(i * 0.09, function()
			Fx.slash(CFrame.new(to + Vector3.new(0, i * 0.9 - 0.4, 0)) * face.Rotation, i % 2 == 0 and 9 or -12, 13 - i, 4.4, i == 1 and y.hot or y.color, 0.40, i % 2 == 0, y.ink, y.core, y.tex)
			Fx.motes("ember", to, face.RightVector * (i % 2 == 0 and -1 or 1), 1.4)
		end) end
		Fx.hoop(low, 2, 17, 0.5, 0.9, y.hot); Fx.dust(low, 1.8)
		Fx.sound("cut_heavy", to, 1, 0.8); Fx.sound("swing_hatsuhi", to, 1, 0.7)
	elseif k == "claw" then
		for i = -1, 1 do Fx.slash(CFrame.new((face * CFrame.new(i * 0.9, 0, 0)).Position) * face.Rotation, 74, 11 - math.abs(i), 1.7, i == 0 and y.core or y.hot, 0.36 + i * 0.03, true, y.ink, y.core, y.tex) end
		Fx.impact(to, -Vector3.yAxis, 1.7, y.hot); Fx.rocks(low, 6, 0.9); Fx.dust(low, 2); Fx.fissure(low, cf.LookVector, 3 * M, 34 * M)
		Fx.sound("slam", low, 0.8, 1); Fx.sound("cut_heavy", to, 0.9, 0.8)
	else
		Fx.slash(CFrame.new(to) * face.Rotation, 84, 9, 2.6, y.hot, 0.28, false, y.ink, y.core, y.tex); Fx.slash(CFrame.new(to) * face.Rotation, -84, 9, 2.6, y.core, 0.28, true, y.ink, y.core, y.tex)
		Fx.card(to, "burst", 13, math.random(0, 360), y.hot, 0.26, 1.7, 3, true); Fx.impact(to, cf.LookVector, 1.6, y.hot); Fx.motes("ember", to, Vector3.yAxis, 2); Fx.dust(low, 1.2)
		Fx.sound("break", to, 0.8, 0.75); Fx.sound("cut_heavy", to, 0.9, 0.7)
	end
	if mine then Fx.hit(1.35) end
end
-- 九尾の一撃：爪は'''))
ed('client/Grand.luau',
 ('local Fx, Cut, Spirit = part("Fx"), part("Cut"), part("Spirit")','local Fx, Cut, Spirit, Hinode = part("Fx"), part("Cut"), part("Spirit"), part("Hinode")'),
 ('	q.big = Spirit.giant(q.blade, y)','	if q.blade == "hatsuhi" then to(0.3, -0.45, 0.24, -0.20, Color3.fromRGB(176, 190, 232), 0.1); q.big = Hinode.new() return end -- 夜明け前の闇。そこへ陽が昇る\n	q.big = Spirit.giant(q.blade, y)'),
 ('		to(0.1, -1, 0.5, -0.12, WHITE, 0)','		if q.blade == "hatsuhi" then to(0.16, -0.10, 0.34, -0.06, WHITE:Lerp(q.y.hot, 0.18), 0.5) else to(0.1, -1, 0.5, -0.12, WHITE, 0) end -- 初日は、陽の色だけを残す'),
 ('	kyubi = function(q, low, f) -- 九つの尾','''	hatsuhi = function(q, low, f) -- 地平に一筋の光が走り、陽の光が八方へ射す
		local side = f:Cross(Vector3.yAxis)
		local far = low + f * 9 + Vector3.new(0, 1.2, 0)
		Fx.streak(far - side * 70, far + side * 70, 2.6, q.y.core, 0.7); Fx.streak(far - side * 70, far + side * 70, 6, q.y.hot, 0.5)
		for i = -5, 5 do task.delay(0.05 + math.abs(i) * 0.022, function() -- 射す光。根元は細く、先で広い
			if q.off then return end
			local a = i * 0.27
			local d = side * math.sin(a) + Vector3.yAxis * math.cos(a)
			Fx.streak(far + d * 7, far + d * (52 - math.abs(i) * 2), i % 2 == 0 and 2.4 or 1.3, i % 2 == 0 and GOLD or q.y.core, 0.62)
		end) end
		for i = 0, 2 do Fx.slash(CFrame.lookAt(q.mid, q.mid + f), i * 64 - 58, 16 - i * 2, 5.4, i == 1 and q.y.hot or q.y.color, 0.55, i == 1, q.y.ink, q.y.core, q.y.tex) end
		around(8, 8, function(d, i) task.delay(0.10 + i * 0.03, function() if not q.off then Fx.geyser(low + d, 0.95, GOLD, q.y.hot) end end) end)
		Fx.hoop(low + Vector3.new(0, 0.4, 0), 2, 32, 0.8, 1.3, GOLD); Fx.papers(low, 30); Fx.motes("ember", q.mid, Vector3.yAxis, 7)
		Fx.sound("sho", nil, 0.8, 1.2); Fx.sound("suzu", nil, 0.5, 0.6)
	end,
	kyubi = function(q, low, f) -- 九つの尾'''),
 ('local WHITE = Color3.new(1, 1, 1)','local WHITE, GOLD = Color3.new(1, 1, 1), Color3.fromRGB(255, 206, 116)'))
ed('client/Swing.luau',
 ('hataori = "ningyo" }','hataori = "ningyo", hatsuhi = "shishi" }'),
 ('function Swing.hand(','''-- 初日：刃にこもった熱が、地平の一線になって前へ走る。p: 体の中心, n: こもっていた熱（八で満ちる）
function Swing.dawn(p: Vector3, f: Vector3, n: number, mine: boolean)
	local y, g = Style.hatsuhi, p - Vector3.new(0, 2.6, 0)
	local side, k = f:Cross(Vector3.yAxis), 0.45 + n * 0.07
	Fx.sound("swing_hatsuhi", p, 1, 0.75); Fx.sound("kin", p, 0.5 * k, 0.9)
	for i = 0, 4 do task.delay(i * 0.035, function()
		local c = p + f * (4 + i * 5.2) + Vector3.new(0, 0.2, 0)
		local w = side * (5 + i * 3.4) * k
		Fx.streak(c - w, c + w, (1.5 - i * 0.16) * k, i % 2 == 0 and y.core or GOLD, 0.34); Fx.streak(c - w * 1.15, c + w * 1.15, (3.4 - i * 0.3) * k, y.hot, 0.24)
		if i % 2 == 0 then Fx.motes("ember", c, f, 1.5 * k) end
	end) end
	task.delay(0.14, function() -- 一線から、光が噴き上がる
		local c = g + f * 8
		for i = -3, 3 do local b = c + side * i * 3 * k; Fx.streak(b, b + (Vector3.yAxis + side * i * 0.16) * (17 - math.abs(i) * 2) * k, (1.5 - math.abs(i) * 0.2) * k, i % 2 == 0 and GOLD or y.hot, 0.42) end
		Fx.hoop(c, 1.5, 15 * k, 0.5, 0.8 * k, GOLD); Fx.dust(c, 1.4 * k)
		if n >= 8 then Fx.card(c + Vector3.new(0, 4, 0), "burst", 13, math.random(0, 360), GOLD, 0.3, 1.8, 3.2, true); Fx.sound("sho", p, 0.35, 1.5) end
		Fx.sound("cut_heavy", c, 0.95 * k, 0.95); Fx.sound("slam", c, 0.5 * k, 1.25)
		if mine then Fx.hit(0.6 + n * 0.1) end
	end)
end
function Swing.hand('''),
 ('local M = C.M\n','local M = C.M\nlocal GOLD = Color3.fromRGB(255, 206, 116)\n'))
ed('client/Main.client.luau',
 ('	elseif k == "burst" then Swing.burst','	elseif k == "dawn" then local r = a.Character and a.Character:FindFirstChild("HumanoidRootPart"); if r then Swing.dawn(r.Position, r.CFrame.LookVector, b, a == me) end\n	elseif k == "burst" then Swing.burst'),
 ('Forge.of(me).blade == "kyubi" and 1.3 or 1)','BEAST[Forge.of(me).blade] and 1.3 or 1)'),
 ('		a.puppet:update(dt, a.tilt and','		if a.puppet.kami then a.puppet.kami.heat = p:GetAttribute("Heat") or 0 end\n		a.puppet:update(dt, a.tilt and'))
ed('server/World.luau',
 ('"tsuchigumo", "jorogumo" }\nlocal Wear','"tsuchigumo", "jorogumo", "shishi" }\nlocal Wear'),
 ('	if town or chapter == Stage.raid then table.insert(who, "shishi") end\n',''))
ed('server/Main.server.luau',
 ('p:SetAttribute("Fires", 0)','p:SetAttribute("Fires", 0); p:SetAttribute("Heat", 0)'),
 ('function bossDamage(p: Player','''-- 初日：当てた太刀ごとに刃が熱を持ち、溜め斬り（無双の間は締めの太刀も）で、前へ光の一線を放つ
local sweep: (Player, string, number, number, number) -> ()
local function dawn(p: Player, h: any, name: string)
	local s = (C.slash :: any)[name]
	if not s or Forge.of(p).blade ~= "hatsuhi" then return end
	local on, a = clock() < h.musou, C.arts.dawn
	if name == "heavy" or on and s.last then
		local n = h.heat or 0
		if n < 1 then return end
		h.heat = 0; p:SetAttribute("Heat", 0)
		Fx:FireAllClients("dawn", p, n)
		task.delay(0.14, function() if hunters[p] == h then sweep(p, "dawn", a[2] * n, a[3], 0.5) end end)
	elseif clock() - (h.heatAt or 0) > 0.08 then -- 一振りで幾人斬っても、熱は一つ
		h.heatAt = clock()
		h.heat = math.min(a[1], (h.heat or 0) + (on and way(p).dawn or 1)); p:SetAttribute("Heat", h.heat)
	end
end
function bossDamage(p: Player'''),
 ('	if (name == "venom" or','	if s then dawn(p, h, name) end\n	if (name == "venom" or name == "dawn" or'),
 ('	if dead then gain(h, m.def.gain, p); count','	if s and not blocked then dawn(p, h, name) end\n	if dead then gain(h, m.def.gain, p); count'),
 ('local function sweep(p: Player','function sweep(p: Player'))

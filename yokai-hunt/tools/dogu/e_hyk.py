import re
def ed(f,*rs):
    s=open(f).read()
    for a,b in rs:
        assert s.count(a)==1,(f,s.count(a),a[:90]); s=s.replace(a,b)
    W.append((f,s))
W=[]
ed('shared/Config.luau',
 ('\thatsuhi = { name = "初日の出", at','\thyoka = { name = "椿落とし", at = { 0.32, 0.50, 0.68, 0.86, 1.04, 1.22, 1.40, 2.55 }, dmg = 51, last = 374, free = 3.5, wide = 1.3 },\n\thatsuhi = { name = "初日の出", at'),
 ('dawn = { 8, 30, 10 } }','dawn = { 8, 30, 10 }, tsubaki = { 8, 1.1, 10, 25, 2.6 } }'),
 ('光の届き(m)\n','光の届き(m) / tsubaki: 咲いていられる数、ひとりでに砕けるまでの秒、その傷、溜め斬りで砕いた時の一つごとの傷、砕ける広さ(m)\n'),
 ('\thatsuhi = { name = "連獅子"','\thyoka = { name = "雪の座敷", sec = 10, dmg = 1.15, speed = 1.35, tsubaki = 2, hand = { 20, 5, 0.38 } },\n\thatsuhi = { name = "連獅子"'),
 ('\thatsuhi = { { 28, 2','\thyoka = { { 28, 2, 1.5, 0.20, 0.41, 0.48, 0.68, 1.8 }, { 28, 2, 1.5, 0.22, 0.43, 0.49, 0.70, 1.8 }, { 31, 3, 1.7, 0.36, 0.57, 0.62, 0.84, 1.95 }, { 56, 4, 3.0, 0.49, 0.68, 0.90, 1.06, 1.9, true } },\n\thatsuhi = { { 28, 2'))
ed('shared/Buff.luau',('\thatsuhi = { "atk"','\thyoka = { "crit", "gain", "guard" },\n\thatsuhi = { "atk"'),('四章までの刀は二つまで、課金の刀と催しの刀は三つ','四章までの刀は二つまで、五章からの刀・課金の刀・催しの刀は三つ'))
ed('shared/Forge.luau',
 ('\t-- 着せ替えに付いてくる刀。','\thyoka = { name = "氷華", from = "骨女", atk = 120, post = 102, gain = 116, speed = 107, len = 0.8, main = "hanagara", line = "散ることを忘れた花が、いちばん冷たい。", trait = "斬った所に氷の椿が咲き、溜め斬りで一度に砕ける", cost = { hanagara = 6, kanzashi = 2, bachi = 3, tama = 16 } },\n\t-- 着せ替えに付いてくる刀。'),
 ('"hataori", "kyubi", "hatsuhi" }','"hataori", "hyoka", "kyubi", "hatsuhi" }'))
ed('client/Sounds.luau',('\tswing_kyubi = ','\tswing_hyoka = { { swish, 0.66, 1.08, 1.24 }, { { 9119749641, 9119750029 }, 0.4, 1.2, 1.4 }, { { "kin" }, 0.07, 1.5, 1.8 } }, -- 薄い風と、凍る空気と、かすかな氷の鳴り\n\thana_saku = { { { "kin" }, 0.28, 1.7, 2.1 }, { { "yuki1", "yuki2", "yuki3" }, 0.5, 1.5, 1.8 } }, -- 氷が咲く\n\thana_chiru = { { { 9118582938, 9118583900 }, 0.5, 1.9, 2.3 }, { { "kin" }, 0.35, 1.25, 1.5 }, { { "yuki1", "yuki2", "yuki3" }, 0.7, 1.1, 1.3 } }, -- 氷が砕け散る\n\tswing_kyubi = '))
ed('client/Styles.luau',
 ('-- 長い白髪が、墨の筆のように','''-- 氷の羽が逆立つ弧。斬った所に、紅い芯の氷の椿が咲く
St.hyoka = {
	guard = "hyoka_guard", color = rgb(214, 236, 252), ink = rgb(16, 24, 42), core = rgb(244, 251, 255), hot = rgb(156, 212, 250), deep = rgb(54, 96, 158), life = 0.28, motes = "hana", tex = "fx_sl_hyoka",
	arc = { hyoka_1 = { 6, 6.8, 2.9, false, 0.22 }, hyoka_2 = { 55, 6.8, 3.0, true, 0.27 }, hyoka_3 = { 50, 7.4, 3.4, false, 0.42 }, hyoka_4 = { 80, 8.6, 4.0, true, 0.51 } }, heavy = { 14, 9.4, 3.4, false, 0.99 },
	swing = { "swing_hyoka", 0.85, 1.0 }, cut = { 0.95, 1.08 },
	ougi = { turn = 2.4, near = 2.4, clips = { { "hyoka_1", 0.31 }, { "hyoka_2", 0.33 }, { "hyoka_3", 0.47 } }, speed = 2.5, last = { "hyoka_4", 0.57, 0.85, 2.6 } },
}
-- 長い白髪が、墨の筆のように'''),('kyubi = -34, hatsuhi','kyubi = -34, hyoka = -8, hatsuhi'))
ed('client/Spirit.luau',
 ('	hatsuhi = { who = "shishi", n = 1','''	hyoka = { who = "honeonna", n = 1, size = 1.3, idle = "idle", wake = { "veil", 0.2, 1.3 }, fill = { 150, 206, 240, 0.40 }, smoke = 3.2, alpha = 0.95, hit = 0.38, frost = true, foot = { "walk", "run", 2.2, 7, 5.5, 1.8 }, -- 斜め後ろで打掛を引き、扇のように袖で薙ぎ、舞い、三味線の撥で突く
		home = function(_, _) return Vector3.new(-1.9, 0, 0.3) end, rise = Vector3.new(0, 0, 1.4), at = { { "sweep", 0.91, 1.7, 1.0, 0.5 }, { "whirl", 1.30, 2.0, 1.4, 0.6 }, { "thrust", 0.95, 1.7, 1.0, 0.4 } } },
	hatsuhi = { who = "shishi", n = 1'''),
 ('who = "jorogumo" },\n}','who = "jorogumo" },\n	hyoka = { "sweep", 1.47, 2.7, "HandR", 0, 180 },\n}'))
ed('client/Grand.luau',
 ('	if q then\n		if q.big then q.big.stop(); q.big = nil end','	if q then\n		if q.snow then q.snow:Destroy(); q.snow = nil end\n		for _, h in q.hana or {} do h.stop() end\n		q.hana = nil\n		if q.big then q.big.stop(); q.big = nil end'),
 ('	q.big = Spirit.giant(q.blade, y)','''	if q.blade == "hyoka" then -- 音の無い雪が降り、斬るたびに椿が咲いていく
		q.hana = {}
		to(0.3, -0.35, 0.22, -0.10, Color3.fromRGB(196, 214, 246), 0.2)
		if q.mid then q.snow = Fx.spot(q.mid + Vector3.new(0, 13, 0), 6); q.snow.Size = Vector3.new(44, 1, 44); Fx.snow(q.snow, q.snow.Size, 90) end
	end
	q.big = Spirit.giant(q.blade, y)'''),
 ('	local cam = workspace.CurrentCamera.CFrame\n	local dir = cam.RightVector','	local cam = workspace.CurrentCamera.CFrame\n	if q.hana then -- 傷の所に、氷の椿。止めまで散らない\n		local b = n * 2.4\n		table.insert(q.hana, Fx.hana(q.mid + cam.RightVector * math.cos(b) * (1.6 + n * 0.28) + cam.UpVector * (math.sin(b) * (1.2 + n * 0.16) + 0.6) - cam.LookVector * 1.2, 2.9 + n % 3 * 0.7, n * 47, 5))\n		Fx.sound("hana_saku", q.mid, 0.9, 0.85 + n * 0.05)\n	end\n	local dir = cam.RightVector'),
 ('	hatsuhi = function(q, low, f) --','''	hyoka = function(q, low, f) -- 咲いた椿が一度に落ち、地に巨きな氷の花が開いて、花びらが降る
		local side = f:Cross(Vector3.yAxis)
		for i, h in q.hana or {} do task.delay(i * 0.018, function() h.stop(true) end) end
		q.hana = nil
		local big = Fx.hana(q.mid + f * 5 + Vector3.new(0, 7, 0), 25, 18, 1.5)
		task.delay(0.55, function() big.stop(not q.off) end)
		for i = -2, 2 do Fx.frost(low, CFrame.Angles(0, i * 0.5, 0):VectorToWorldSpace(f), 26 - math.abs(i) * 3, 90, 1.15) end
		around(7, 6, function(d, i) task.delay(i * 0.014, function() if not q.off then Fx.bloom(low + d, 1.7, 0.8) end end) end)
		around(9, 14, function(d, i) task.delay(0.10 + i * 0.014, function() if not q.off then Fx.bloom(low + d, 1.25, 0.7) end end) end)
		for i = 0, 2 do Fx.hoop(low + Vector3.new(0, 0.4 + i * 0.7, 0), 2, 30 - i * 6, 0.8, 1.2 - i * 0.3, i == 1 and q.y.hot or q.y.core) end
		for i = 1, 12 do task.delay(0.15 + i * 0.05, function() if not q.off then Fx.motes("hana", low + side * math.random(-14, 14) + f * math.random(-4, 14) + Vector3.new(0, 11, 0), -Vector3.yAxis * 0.4, 0.8) end end) end
		Fx.chill(q.mid, 5); Fx.sound("hana_chiru", nil, 1, 0.6); Fx.sound("kin", nil, 0.7, 0.8); Fx.sound("v_shamisen", nil, 0.9, 0.7)
	end,
	hatsuhi = function(q, low, f) --'''))
ed('client/Swing.luau',
 ('hatsuhi = "shishi" }','hatsuhi = "shishi", hyoka = "honeonna" }'),
 ('-- 初日：刃にこもった熱が、地平','''-- 氷華：斬った所に、氷の椿が咲く。key: 使い手と番号, d: 所
local hana: { [string]: any } = {}
function Swing.plant(key: string, d: Vector3)
	if hana[key] then hana[key].stop() end
	hana[key] = Fx.hana(d, 1.9 + math.random() * 0.6, math.random(0, 360), C.arts.tsubaki[2] + 1.2)
	Fx.sound("hana_saku", d, 0.55)
end
-- 咲いた椿が砕ける。all: 溜め斬りで、まとめて散らす
function Swing.scatter(keys: { string }, all: boolean, mine: boolean)
	local y, n, sum = Style.hyoka, 0, Vector3.zero
	for i, k in keys do
		local h = hana[k]
		hana[k] = nil
		if not h then continue end
		n += 1; sum += h.at
		task.delay(all and 0.10 + i * 0.012 or 0, function() h.stop(true) end)
	end
	if n == 0 then return end
	local c = sum / n
	if not all then Fx.sound("hana_chiru", c, 0.55, 1.1) return end
	task.delay(0.12, function()
		local k = 0.6 + n * 0.09
		local g = c - Vector3.new(0, 1.0 * M, 0)
		Fx.card(c, "burst", 6 + n * 0.8, math.random(0, 360), y.hot, 0.26, 1.8, 3, true); Fx.card(c, "ring", 4 + n * 0.4, 0, y.core, 0.36, 2.8, 2)
		for i = 1, math.min(5, n) do local a = i * 2.4; Fx.bloom(g + Vector3.new(math.cos(a), 0, math.sin(a)) * (1.5 + i * 0.7), 0.6 + n * 0.05, 0.5) end
		Fx.chill(c, 2 * k); Fx.impact(c, Vector3.yAxis, k, y.hot)
		Fx.sound("hana_chiru", c, 1, 0.8); Fx.sound("cut_heavy", c, 0.9, 1.05)
		if mine then Fx.hit(math.min(1.5, 0.6 + n * 0.1)) end
	end)
end
-- 初日：刃にこもった熱が、地平'''))
ed('client/Main.client.luau',('	elseif k == "reel" then','	elseif k == "tsubaki" then Swing.plant(a.Name .. b, d)\n	elseif k == "scatter" then local l = {}; for _, i in b do table.insert(l, a.Name .. i) end; Swing.scatter(l, c, a == me)\n	elseif k == "reel" then'))
ed('client/Trial.luau',
 ('hatsuhi = "大獅子が','hyoka = "骨女が打掛をひるがえして舞い、椿が二つずつ咲く", hatsuhi = "大獅子が'),
 ('chain() end; if id == "hataori" or id == "hatsuhi" then table','chain() end; if id == "hataori" or id == "hatsuhi" or id == "hyoka" then table'),
 ('k == "heavy" then if id == "hataori" or id == "hatsuhi" then','k == "heavy" then if id == "hataori" or id == "hatsuhi" or id == "hyoka" then'),
 ('cur.weave, cur.heat = false, nil, nil, {}, 0, nil, nil, 0, 0, 0','cur.weave, cur.heat, cur.hana = false, nil, nil, {}, 0, nil, nil, 0, 0, 0, {}'),
 ('				if cur.id == "hataori" then\n','''				if cur.id == "hyoka" and n ~= "heavy" then for i = 1, cur.hot and 2 or 1 do
					cur.bud = (cur.bud or 0) + 1
					local key, l = KEY .. cur.bud, cur.hana
					if #l >= C.arts.tsubaki[1] then break end
					table.insert(l, key)
					Swing.plant(key, at + r.CFrame:VectorToWorldSpace(Vector3.new(math.random(-14, 14) / 10, math.random(-10, 14) / 10, 0.5)))
					later(C.arts.tsubaki[2], function() local j = table.find(l, key); if j then table.remove(l, j); Swing.scatter({ key }, false, true); knock(18, w) end end)
				end end
				if cur.id == "hataori" then
'''),
 ('			if (n == "heavy" or cur.hot and s.last) and (cur.weave','			if (n == "heavy" or cur.hot and s.last) and cur.hana and #cur.hana > 0 then local l = cur.hana; cur.hana = {}; Swing.scatter(l, true, true); later(0.12, function() knock(40 + #l * 8, w); chaff(mid(), 2) end) end\n			if (n == "heavy" or cur.hot and s.last) and (cur.weave'))
ed('client/Fx.luau',
 ('-- 冷気と、細かな氷の粒\n','''-- 宙に咲く氷の椿。sec のあと、ひとりでに消える。stop(true) で砕け散る
function Fx.hana(p: Vector3, size: number, rot: number, sec: number): any
	local g = board(p, size * 1.35, sec + 0.4, 1.15)
	local o: any = { at = p, on = true }
	local function pic(id: string, k: number, clear: number): ImageLabel
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency, i.Image, i.AnchorPoint, i.Position, i.ImageTransparency = 1, id, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), clear
		i.Size, i.Rotation, i.Parent = UDim2.fromScale(0.08, 0.08), rot - 70, g
		Tween:Create(i, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromScale(k, k), Rotation = rot }):Play()
		return i
	end
	local halo = pic(HIT, 1, 0.55)
	halo.ImageRectOffset, halo.ImageRectSize, halo.ImageColor3, halo.ZIndex = QUAD.burst, Vector2.new(512, 512), ICE, 0
	local a = pic(img("fx_hana"), 0.72, 0)
	Fx.chill(p, 0.25 + size * 0.05)
	function o.stop(crash: boolean?)
		if not o.on then return end
		o.on = false
		if not g.Parent then return end
		local t = TweenInfo.new(crash and 0.12 or 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		Tween:Create(halo, t, { ImageTransparency = 1 }):Play()
		Tween:Create(a, t, { ImageTransparency = 1, Size = UDim2.fromScale(crash and 0.98 or 0.6, crash and 0.98 or 0.6) }):Play()
		if crash then Fx.motes("hana", p, Vector3.yAxis * 0.4, 0.45 + size * 0.09) end
		Debris:AddItem(g.Parent, 0.35)
	end
	task.delay(sec, o.stop)
	return o
end
-- 冷気と、細かな氷の粒
'''),
 ('	elseif kind == "venom" then --','''	elseif kind == "hana" then -- 凍った花びらが回りながら落ち、氷の粒が光る
		burst(p, 6 * k, { Texture = img("p_hanabira"), Lifetime = NumberRange.new(0.7, 1.6), Speed = NumberRange.new(5, 17), SpreadAngle = Vector2.new(180, 180), Drag = 2.8, Acceleration = Vector3.new(0, -9, 0) + dir * 8, Size = seq(0, 0.5, 0.15, 0.62, 0.8, 0.55, 1, 0.2), Transparency = seq(0, 0, 0.8, 0.1, 1, 1), LightEmission = 0, LightInfluence = 0.5, Brightness = 1.3, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-260, 260) })
		burst(p, 9 * k, { Texture = SPARK, Lifetime = NumberRange.new(0.3, 0.8), Speed = NumberRange.new(9, 28), SpreadAngle = Vector2.new(180, 180), Drag = 2.6, Acceleration = Vector3.new(0, -22, 0) + dir * 9, Size = seq(0, 0.5, 0.6, 0.3, 1, 0), LightEmission = 0.9, LightInfluence = 0, Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(Color3.fromRGB(240, 250, 255), Color3.fromRGB(150, 204, 246)) })
	elseif kind == "venom" then --'''))
ed('server/Main.server.luau',
 ('function bossDamage(p: Player','''-- 氷華：当てた太刀ごとに、その所へ氷の椿が咲き、少し遅れてひとりでに砕ける。溜め斬り（無双の間は締めの太刀も）で、残らず一度に砕ける
local prick: (Player, { Vector3 }, number) -> ()
local bud = 0
local function camellia(p: Player, h: any, name: string, pos: Vector3)
	local s, a = (C.slash :: any)[name], C.arts.tsubaki
	if not s or Forge.of(p).blade ~= "hyoka" then return end
	h.hana = h.hana or {}
	local on = clock() < h.musou
	if name == "heavy" or on and s.last then
		local l, ids, at = h.hana, {}, {}
		if #l == 0 then return end
		h.hana = {}
		for i, q in l do ids[i], at[i] = q.id, q.pos end
		Fx:FireAllClients("scatter", p, ids, true)
		task.delay(0.12, function() if hunters[p] == h then prick(p, at, a[4]) end end)
		return
	end
	for i = 1, on and way(p).tsubaki or 1 do
		if #h.hana >= a[1] then return end
		bud += 1
		local q = { id = bud, pos = pos + Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.7, 1), rng:NextNumber(-1, 1)) * (i == 1 and 0.7 or 1.8) }
		table.insert(h.hana, q)
		Fx:FireAllClients("tsubaki", p, q.id, nil, q.pos)
		task.delay(a[2], function()
			local j = hunters[p] == h and table.find(h.hana, q)
			if not j then return end
			table.remove(h.hana, j)
			Fx:FireAllClients("scatter", p, { q.id }, false)
			prick(p, { q.pos }, a[3])
		end)
	end
end
function bossDamage(p: Player'''),
 ('	if s then dawn(p, h, name) end\n	if (name == "venom" or','	if s then dawn(p, h, name); camellia(p, h, name, pos) end\n	if (name == "venom" or name == "tsubaki" and (amount or 0) > 40 or'),
 ('	if s and not blocked then dawn(p, h, name) end\n','	if s and not blocked then dawn(p, h, name); camellia(p, h, name, pos) end\n'),
 ('function sweep(p: Player','''-- 砕けた椿の傷。同じ相手の近くの花は、一つの傷にまとめる
function prick(p: Player, at: { Vector3 }, dmg: number)
	local ph, far = State:GetAttribute("Phase"), C.arts.tsubaki[5]
	if ph == "path" then
		local hit, order = {}, {}
		for _, q in at do for _, m in Mobs.around(q, far) do if not hit[m] then hit[m] = { 0, q }; table.insert(order, m) end; hit[m][1] += 1 end end
		for _, m in order do if Mobs.live[m.uid] then strike(p, "tsubaki", m.uid, dmg * hit[m][1], hit[m][2]) end end
	elseif ph == "fight" then
		local x, z = where()
		local n = 0
		for _, q in at do if (Vector3.new(x - q.X, 0, z - q.Z)).Magnitude < (far + 1) * M then n += 1 end end
		if n > 0 then bossDamage(p, "tsubaki", "body", at[1], dmg * n) end
	end
end
function sweep(p: Player'''))
if __name__=='__main__':
    for f,s in W: open(f,'w').write(s)

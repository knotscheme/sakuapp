import sys; sys.path.insert(0, '/tmp/claude-0/s/610201669388/scratchpad')
W={}
def ed(f,*rs):
    s=W.get(f) or open(f).read()
    for a,b in rs:
        assert s.count(a)==1,(f,s.count(a),a[:90]); s=s.replace(a,b)
    W[f]=s
ed('shared/Config.luau',
 ('\thatsuhi = { name = "初日の出", at','\tyuibi = { name = "三十一の灯", at = { 0.32, 0.50, 0.68, 0.86, 1.04, 1.22, 1.40, 2.75 }, dmg = 50, last = 372, free = 3.8, wide = 1.55, heal = 40 },\n\thatsuhi = { name = "初日の出", at'),
 ('tsubaki = { 8, 1.1, 10, 25, 2.6 }','tsubaki = { 8, 1.1, 10, 25, 2.6 }, tomoru = { 8, 7, 0, 33, 2.6, 1.2 }'),
 ('\thatsuhi = { name = "連獅子"','\tyuibi = { name = "里灯り", sec = 10, dmg = 1.15, speed = 1.35, tsubaki = 2, heal = 1, hand = { 20, 5, 0.38 } },\n\thatsuhi = { name = "連獅子"'),
 ('\thatsuhi = { { 28, 2','\tyuibi = { { 28, 2, 1.5, 0.26, 0.46, 0.52, 0.74, 1.85 }, { 28, 2, 1.5, 0.22, 0.42, 0.48, 0.70, 1.8 }, { 31, 3, 1.7, 0.41, 0.59, 0.66, 0.88, 2.0 }, { 55, 4, 3.0, 0.42, 0.62, 0.86, 1.02, 1.85, true } },\n\thatsuhi = { { 28, 2'))
ed('shared/Buff.luau',('\thatsuhi = { "atk"','\tyuibi = { "heal", "guard" },\n\thatsuhi = { "atk"'))
ed('shared/Forge.luau',
 ('\t-- 着せ替えに付いてくる刀。','\t-- gift: 打つのではなく、もらう刀\n\tyuibi = { name = "結灯", from = "開発者", gift = true, atk = 116, post = 102, gain = 114, speed = 106, len = 0.75, main = "abura", line = "消えた灯りを、もう一度、結ぶ。", trait = "斬った所に灯籠がともり、溜め斬りで一度に飛んで、体力が戻る", cost = {}, how = "里の開発者からもらう" },\n\t-- 着せ替えに付いてくる刀。'),
 ('"hyoka", "kyubi", "hatsuhi" }','"hyoka", "yuibi", "kyubi", "hatsuhi" }'))
ed('client/Sounds.luau',('\tswing_kyubi = ','\tswing_yuibi = { { swish, 0.64, 0.92, 1.06 }, { { 9119749641, 9119750029 }, 0.3, 0.7, 0.82 }, { { "furin" }, 0.05, 1.1, 1.3 } }, -- 風と、灯りの揺れる息と、遠い風鈴\n\thi_tomoru = { { { 9119749641, 9119750029 }, 0.3, 1.6, 1.9 }, { { "suzu1", "suzu2", "suzu3" }, 0.09, 1.3, 1.6 } }, -- 灯りがともる\n\thi_tobu = { { { 9119749641, 9119750029 }, 0.7, 0.8, 1.0 }, { swish, 0.35, 0.7, 0.85 } }, -- 灯りが飛んで、爆ぜる\n\tswing_kyubi = '))
ed('client/Styles.luau',
 ('-- 長い白髪が、墨の筆のように','''-- 細い弧に、糸でつないだ灯りが並ぶ。斬った所に、小さな灯籠がともる
St.yuibi = {
	guard = "yuibi_guard", color = rgb(255, 226, 178), ink = rgb(14, 18, 34), core = rgb(255, 244, 220), hot = rgb(255, 168, 72), deep = rgb(132, 52, 12), life = 0.30, motes = "ember", tex = "fx_sl_yuibi",
	arc = { yuibi_1 = { 55, 6.4, 2.4, true, 0.28 }, yuibi_2 = { -46, 6.2, 2.4, true, 0.24 }, yuibi_3 = { 14, 7.2, 2.6, true, 0.44 }, yuibi_4 = { -82, 8.4, 3.4, false, 0.45 } }, heavy = { 14, 9.2, 3.0, false, 0.99 },
	swing = { "swing_yuibi", 0.85, 1.0 }, cut = { 0.95, 1.02 },
	ougi = { rise = 1.2, turn = 2.3, near = 2.4, clips = { { "yuibi_1", 0.34 }, { "yuibi_2", 0.32 }, { "yuibi_3", 0.49 } }, speed = 2.4, last = { "yuibi_4", 0.52, 0.88, 2.6 } },
}
-- 長い白髪が、墨の筆のように'''),('hyoka = -8, hatsuhi','hyoka = -8, yuibi = 18, hatsuhi'))
ed('client/Spirit.luau',
 ('local Spirit = {}\n','local Toro = require(script.Parent:WaitForChild("Toro")) :: any -- 結灯は、妖怪ではなく灯籠が巡る\nlocal Spirit = {}\n'),
 ('	local a = live[key]\n	if not a or a.off then return end\n	local d = a.def\n','	Toro.strike(key, step, last)\n	local a = live[key]\n	if not a or a.off then return end\n	local d = a.def\n'),
 ('	if a and a.blade ~= blade then drop(a); live[key] = nil; a = nil end\n','	if a and a.blade ~= blade then drop(a); live[key] = nil; a = nil end\n	Toro.follow(key, on and blade == "yuibi", cf, dt)\n	if blade == "yuibi" then return end\n'),
 ('function Spirit.hide(key: any, sec: number?) ','function Spirit.hide(key: any, sec: number?) Toro.hide(key, sec or 1.5); '),
 ('function Spirit.drop(key: any) ','function Spirit.drop(key: any) Toro.drop(key); '))
ed('client/Grand.luau',
 ('local Glitch = part("Glitch")','local Glitch, Toro = part("Glitch"), part("Toro")'),
 ('	if q.blade == "hyoka" then -- 音の無い','	if q.blade == "yuibi" then to(0.3, -0.15, 0.26, -0.16, Color3.fromRGB(168, 184, 232), 0.3); q.big = Toro.new(q.mid) return end -- 夜が深くなり、灯籠が昇りはじめる\n	if q.blade == "hyoka" then -- 音の無い'),
 ('if q.blade == "hatsuhi" then to(0.16,','if q.blade == "yuibi" then to(0.16, -0.05, 0.30, -0.14, WHITE:Lerp(q.y.hot, 0.14), 0.6) elseif q.blade == "hatsuhi" then to(0.16,'),
 ('	hatsuhi = function(q, low, f) --','''	yuibi = function(q, low, f) -- 降りそそいだ灯りが柱になって立ち、輪が広がり、小さな灯りが帰っていく
		local side = f:Cross(Vector3.yAxis)
		for i = 0, 2 do Fx.hoop(low + Vector3.new(0, 0.4 + i * 0.8, 0), 2, 32 - i * 7, 0.9, 1.3 - i * 0.3, i == 1 and q.y.hot or q.y.core) end
		Fx.geyser(low, 1.7, q.y.core, q.y.hot)
		around(6, 6, function(d, i) task.delay(0.04 + i * 0.05, function() if not q.off then Fx.geyser(low + d, 1.0, q.y.hot, q.y.deep); Fx.motes("ember", low + d, Vector3.yAxis, 1.4) end end) end)
		around(10, 13, function(d, i) task.delay(0.16 + i * 0.03, function() if not q.off then Fx.geyser(low + d, 0.6, GOLD, q.y.hot) end end) end)
		for i = -3, 3 do Fx.streak(low + side * i * 2.4, low + side * i * 3.4 + Vector3.new(0, 30 - math.abs(i) * 4, 0), 1.8 - math.abs(i) * 0.3, i % 2 == 0 and q.y.core or q.y.hot, 0.6) end
		Fx.sound("bell", nil, 0.7, 1.15); Fx.sound("hi_tobu", nil, 1, 0.6)
		Toro.home(low, function() return q.off == true end)
	end,
	hatsuhi = function(q, low, f) --'''))
ed('client/Swing.luau',
 ('local hana: { [string]: any } = {}\nfunction Swing.plant(key: string, d: Vector3)\n	if hana[key] then hana[key].stop() end\n','''local hana: { [string]: any } = {}
function Swing.plant(key: string, d: Vector3, blade: string?)
	if hana[key] then hana[key].stop() end
	if blade == "yuibi" then hana[key] = Toro.light(d, 1.5 + math.random() * 0.3, C.arts.tomoru[2]); Fx.sound("hi_tomoru", d, 0.5) return end -- 結灯：灯籠がともる
'''),
 ('function Swing.scatter(keys: { string }, all: boolean, mine: boolean)\n','''function Swing.scatter(keys: { string }, all: boolean, mine: boolean, to: Vector3?, home: (() -> Vector3)?)
	if to then -- 結灯：灯籠が、斬った相手へ一度に飛ぶ。少しの灯りは、使い手へ戻る
		local n, y = 0, Style.yuibi
		for _, k in keys do
			local h = hana[k]
			hana[k] = nil
			if h and h.on then n += 1; h.fly(to + Vector3.new(math.random(-8, 8), math.random(-8, 10), math.random(-8, 8)) / 10, n * 0.018, n % 2 * 2 - 1) end
		end
		if n == 0 then return end
		Fx.sound("hi_tobu", to, 0.8, 1.2)
		task.delay(0.24, function()
			local k = 0.6 + n * 0.09
			Fx.card(to, "burst", 6 + n * 0.8, math.random(0, 360), y.hot, 0.28, 1.8, 3, true); Fx.card(to, "ring", 4 + n * 0.4, 0, y.core, 0.36, 2.8, 2)
			Fx.motes("ember", to, Vector3.yAxis, 1 + n * 0.25); Fx.geyser(to - Vector3.new(0, 1.0 * M, 0), k * 0.8, y.hot, y.deep); Fx.impact(to, Vector3.yAxis, k, y.hot)
			Fx.sound("hi_tobu", to, 1, 0.75); Fx.sound("cut_heavy", to, 0.9, 1.0)
			if mine then Fx.hit(math.min(1.5, 0.6 + n * 0.1)) end
			if home then Fx.drain(to, home, math.ceil(n / 2)) end
		end)
		return
	end
'''),
 ('local Glitch = require(script.Parent:WaitForChild("Glitch")) :: any\n','local Glitch = require(script.Parent:WaitForChild("Glitch")) :: any\nlocal Toro = require(script.Parent:WaitForChild("Toro")) :: any\n'))
ed('client/Main.client.luau',
 ('then Swing.plant(a.Name .. b, d)','then Swing.plant(a.Name .. b, d, Forge.of(a).blade)'),
 ('Swing.scatter(l, c, a == me)','Swing.scatter(l, c, a == me, d, d and actors[a] and function() return actors[a] and actors[a].puppet:at("Chest").Position or d end)'))
ed('client/Trial.luau',
 ('hyoka = "骨女が','yuibi = "灯籠が六つまわりを巡り、太刀に合わせて飛ぶ", hyoka = "骨女が'),
 ('chain() end; if id == "hataori" or id == "hatsuhi" or id == "hyoka"','chain() end; if id == "hataori" or id == "hatsuhi" or id == "hyoka" or id == "yuibi"'),
 ('k == "heavy" then if id == "hataori" or id == "hatsuhi" or id == "hyoka"','k == "heavy" then if id == "hataori" or id == "hatsuhi" or id == "hyoka" or id == "yuibi"'),
 ('				if cur.id == "hyoka" and n ~= "heavy" then','				if (cur.id == "hyoka" or cur.id == "yuibi") and n ~= "heavy" then'),
 ('Vector3.new(math.random(-14, 14) / 10, math.random(-10, 14) / 10, 0.5)))\n					later(C.arts','Vector3.new(math.random(-14, 14) / 10, math.random(-10, 14) / 10, 0.5)), cur.id)\n					if cur.id == "hyoka" then later(C.arts'),
 ('Swing.scatter({ key }, false, true); knock(18, w) end end)\n','Swing.scatter({ key }, false, true); knock(18, w) end end) end\n'),
 ('cur.hana = {}; Swing.scatter(l, true, true); later','cur.hana = {}; Swing.scatter(l, true, true, cur.id == "yuibi" and mid() or nil, function() return p:at("Chest").Position end); later'))
ed('client/Gear.luau',('or not has and not def.outfit and def.cost','or not has and not def.outfit and not def.gift and def.cost'),('lv == nil and not def.outfit and def.cost','lv == nil and not def.outfit and not def.gift and def.cost'))
ed('server/Save.luau',
 ('		if now == nil then cost = Forge.swords[id].cost else','		if now == nil and Forge.swords[id].gift then return nil end -- もらう刀は、打てない\n		if now == nil then cost = Forge.swords[id].cost else'),
 ('-- 取引\n','''-- 開発者から渡る刀。一人に一本。返す物：渡せたか
function Save.gift(p: Player, id: string): boolean
	local b, s = books[p], Forge.swords[id]
	if not b or not b.ok or not s or not s.gift or b.d.code["gift_" .. id] or b.d.gear[id] and not b.admin then return false end
	add(p, { gear = { [id] = 0 }, code = { ["gift_" .. id] = true }, use = { blade = id } })
	task.spawn(Save.flush, p)
	return true
end
-- 取引
'''),
 ('	local r = {}\n	for _, k in Letters.order','	p:SetAttribute("Gift", d.code.gift_yuibi == true)\n	local r = {}\n	for _, k in Letters.order'))
ed('server/Village.luau',
 ('		if name == "tell" and (what == "sayo_told"','''		if name == "gift" then -- 開発者：コミュニティに入っている人へ、結灯を一本
			local now = os.clock()
			if now - (f.gift or -9) < 2 then return end
			f.gift = now
			local r = rootOf(p)
			if not r or (Vector3.new(r.Position.X, 0, r.Position.Z) - World.at(V.npc.kaihatsu[1], V.npc.kaihatsu[2], 0)).Magnitude > 8 * M then return end
			local ok, mine = pcall(function() return p:IsInGroup(GROUP) end)
			if ok and not mine then -- 入ったばかりの人は、聞き直さないと分からない
				local ok2, l = pcall(function() return game:GetService("GroupService"):GetGroupsAsync(p.UserId) end)
				if ok2 then for _, g in l do if g.Id == GROUP then mine = true end end end
			end
			if not p.Parent then return end
			if not ok then Fx:FireClient(p, "gift", "fail") return end
			if not mine then Fx:FireClient(p, "gift", "need") return end
			if Save.gift(p, "yuibi") then Fx:FireClient(p, "forged", "yuibi", 0) end
			return
		end
		if name == "tell" and (what == "sayo_told"'''))
ed('server/Main.server.luau',
 ('	local s, a = (C.slash :: any)[name], C.arts.tsubaki\n	if not s or Forge.of(p).blade ~= "hyoka" then return end','	local blade = Forge.of(p).blade\n	local s, a = (C.slash :: any)[name], blade == "yuibi" and C.arts.tomoru or C.arts.tsubaki\n	if not s or blade ~= "hyoka" and blade ~= "yuibi" then return end'),
 ('''		Fx:FireAllClients("scatter", p, ids, true)
''','''		if blade == "yuibi" then -- 灯籠は、斬った相手へ飛び、灯りの数だけ体力が戻る
			for i in at do at[i] = pos end
			Fx:FireAllClients("scatter", p, ids, true, pos)
			task.delay(0.24, function() if hunters[p] == h then prick(p, at, a[4]); if not h.down then h.hp = math.min(topOf(p), h.hp + a[6] * #at); show(p, h) end end end)
			return
		end
		Fx:FireAllClients("scatter", p, ids, true)
'''),
 ('			table.remove(h.hana, j)\n			Fx:','			table.remove(h.hana, j)\n			if blade == "yuibi" then return end -- 灯籠は、静かに消える\n			Fx:'))
for f,s in W.items(): open(f,'w').write(s)

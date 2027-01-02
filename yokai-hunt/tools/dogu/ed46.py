import os; exec(open(os.environ['S']+'/e70.py').read())
ed('rbx/src/shared/Forge.luau',('split: number, foot','split: number, breath: number, keep: number, bloom: number, hold: number, foot'),
('split = c == "hasami" and 1.15 or 1, foot = 1,','split = c == "hasami" and 1.15 or 1, breath = c == "kochochin" and 1.5 or 1, keep = c == "tekagami" and 0.15 or 0, bloom = c == "tsubaki" and 1.2 or 1, hold = c == "kushi" and 0.6 or 1, foot = c == "yukibana" and 1.08 or 1,'),
('水を飲む間も、体力の戻りが五割速くなる','駆ける息が、五割長く続く'),('避けられる間が、少し長くなる','足が、八分速くなる'),('受ける傷が半分になる','受ける傷が、四割減る'))
ed('rbx/src/server/Main.server.luau',('dmg = math.ceil(dmg * C.musou.guard) end','dmg = math.ceil(dmg * C.musou.guard * Forge.of(p).hold) end'),
('	if name == "heavy" then base *= Forge.of(p).deep end','	if clock() < (h.bloom or 0) then base *= Forge.of(p).bloom end -- 椿の飾り：見切ったあとの、五秒\n	if name == "heavy" then base *= Forge.of(p).deep end'),
('			h.jinki, h.musou, h.safe = 0, now','			h.jinki, h.musou, h.safe = Forge.of(p).keep * C.musou.need, now'),
('		gain(h, C.musou.parry * Forge.of(p).parry, p)\n','		gain(h, C.musou.parry * Forge.of(p).parry, p)\n		h.bloom = now + 5\n'))
ed('rbx/src/client/Dash.luau',('step = 0','step = 0') if False else ('Dash.v - dt / D.sec)','Dash.v - dt / D.sec / (Dash.long or 1))'))
ed('rbx/src/client/Main.client.luau',('+ Forge.of(me).wide end; fit()','+ Forge.of(me).wide; Dash.long = Forge.of(me).breath end; fit()'))
ed('rbx/src/client/After.luau',('-- 始まり：石が砕け、霧が里へ寄せ','''-- 五章：雪の中庭。迎えを待ちながら、三味線を弾いていた冬
S[15] = { sec = 27, stay = true, base = 0, cam = function(t: number)
	local p, l
	if t < 6.2 then p, l = view(0, { -4.6, 99, 3.4 }, { 0, 112, 1.6 }, { -3.2, 102, 2.5 }, t / 6.2); return p, l, 48 end
	if t < 14.0 then p, l = view(0, { 1.75, 108.9, 1.25 }, { 0, 111.4, 1.12 }, { 1.45, 109.2, 1.22 }, (t - 6.2) / 7.8); return p, l, 38 end
	if t < 21.2 then p, l = view(0, { -1.7, 109.6, 1.45 }, { 0.05, 111.35, 1.18 }, { -1.5, 109.8, 1.42 }, (t - 14) / 7.2); return p, l, 34 end
	p, l = view(0, { 0.9, 114.8, 2.2 }, { 0, 100, 0.7 }, { 1.2, 116.2, 2.7 }, (t - 21.2) / 5.8)
	return p, l, 46
end, open = function(c: any)
	local host = Fx.spot(at(0, 0, 108, 10), 27)
	c.snow = Fx.snow(host, Vector3.new(26, 0.4, 26) * M, 90)
	c.at(0.2, function() c.cast("shino", 0, 111.4, 0, 100) end)
	for i, k in { 1, 2, 1, 3, 2, 1, 1, 2, 3 } do c.at(0.6 + i * 0.86 + (i % 3) * 0.18, function() Fx.sound("sham" .. k, nil, 0.32, 0.97) end) end
	c.at(2.2, function() c.say("shino12") end)
	c.at(7.0, function() c.pose("shino", "talk"); c.say("shino13") end)
	c.at(14.4, function() c.turn("shino", -3, 104, "look") end) -- 廊下を通る者が、目を伏せて、過ぎる
	for i = 0, 5 do c.at(14.6 + i * 0.5, function() Fx.sound("step_wood", nil, 0.34 - i * 0.05, 0.9) end) end
	c.at(16.0, function() c.say("shino14") end)
	c.at(21.4, function() c.turn("shino", 0, 100, "idle"); Fx.sound("sham3", nil, 0.4, 0.92) end)
	c.at(25.8, function() c.leave("shino") end)
end, shut = function(c: any) if c.snow then c.snow.Rate = 0 end end }
-- 五章の終わり：大門。番頭が、知っている客にするように、頭を下げる
S[5] = { sec = 22, cam = function(t: number)
	local p, l
	if t < 7.4 then p, l = view(0, { -2.6, -186.5, 1.7 }, { 0.6, -203, 1.9 }, { -2.1, -189.5, 1.62 }, t / 7.4); return p, l, 48 end
	if t < 14.6 then p, l = view(0, { -0.75, -194.9, 1.52 }, { 1.05, -197.0, 1.34 }, { -0.5, -195.1, 1.5 }, (t - 7.4) / 7.2); return p, l, 38 end
	p, l = view(0, { 1.9, -198.6, 1.55 }, { -0.7, -194.6, 1.42 }, { 2.3, -199.2, 1.62 }, (t - 14.6) / 7.4)
	return p, l, 42
end, open = function(c: any)
	c.at(0.1, function() c.cast("hero", -0.6, -193.4, 1.0, -197); c.cast("banto", 1.05, -197.0, -0.6, -193.4); local a = c.folk.hero; if a then a.p:play("idle", { fade = 0 }) end end)
	c.at(1.2, function() c.text("雪は、やんでいた。大門の下に、一人だけ、人がいる。", 4.6) end)
	c.at(5.6, function() c.pose("banto", "bow", 0.9); Fx.sound("rustle", nil, 0.4, 0.8) end)
	c.at(6.6, function() c.say("banto1") end)
	c.at(9.4, function() c.pose("banto", "talk"); c.say("banto2") end)
	c.at(14.8, function() c.say("nanashi19") end)
	c.at(16.6, function() Fx.sound("bell", nil, 0.45, 0.45); c.text("この街に、来た覚えは、ない。……連れの、覚えも。", 4.8) end)
end }

-- 始まり：石が砕け、霧が里へ寄せ'''))

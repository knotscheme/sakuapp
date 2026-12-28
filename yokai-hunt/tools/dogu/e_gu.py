import re
def ed(p,*rs):
    s=open(p).read()
    for a,b in rs:
        assert s.count(a)==1,(p,s.count(a),a[:90]); s=s.replace(a,b)
    open(p,'w').write(s)
ed('client/Guren.luau',("Guren.HOT, Guren.DEEP = HOT, DEEP","Guren.HOT, Guren.DEEP, Guren.CORE = HOT, DEEP, CORE"),("-- 避けた時：足元から炎の輪","Guren.blaze = blaze\n-- 避けた時：足元から炎の輪"))
C='shared/Config.luau'
ed(C,('	hatsuhi = { name = "初日の出"','	guren = { name = "鬼の腕", at = { 0.40, 0.62, 0.84, 1.06, 1.28, 1.50, 2.80 }, dmg = 60, last = 384, free = 4.0, wide = 1.55 },\n	hatsuhi = { name = "初日の出"'),
("kage = { 8, 7, 0, 36, 2.6, 0 }","kage = { 8, 7, 0, 36, 2.6, 0 }, yakedo = { 8, 7, 0, 38, 2.6, 0 }"),
('	hatsuhi = { name = "連獅子"','	guren = { name = "焦熱", sec = 10, dmg = 1.25, speed = 1.3, tsubaki = 2, hand = { 24, 5, 0.38 } },\n	hatsuhi = { name = "連獅子"'),
("	hatsuhi = { { 28, 2,","	guren = { { 30, 3, 1.6, 0.21, 0.39, 0.46, 0.68, 1.85 }, { 29, 2, 1.5, 0.24, 0.41, 0.48, 0.68, 1.85 }, { 32, 3, 1.7, 0.28, 0.46, 0.53, 0.74, 1.85 }, { 58, 5, 3.0, 0.49, 0.68, 0.90, 1.06, 1.9, true } },\n	hatsuhi = { { 28, 2,"))
ed('shared/Forge.luau',('	hatsuhi = { name = "初日", from','	guren = { name = "紅蓮の刀", from = "紅蓮", outfit = "guren", atk = 120, post = 112, gain = 110, speed = 104, len = 0.72, main = "tsuno", line = "鎮めた火ほど、深く燃える。", trait = "斬った所に溶けた傷が残り、溜め斬りで炎の柱が噴き上がる", cost = {}, how = "紅蓮の衣に付いてくる" },\n	hatsuhi = { name = "初日", from'),
('"kyubi", "hatsuhi" }','"kyubi", "guren", "hatsuhi" }'))
ed('client/Swing.luau',('local Fires = require','local Homura = require(script.Parent:WaitForChild("Homura")) :: any\nlocal Fires = require'),
('muen = "gashadokuro", shirasawari','guren = "oni", muen = "gashadokuro", shirasawari'),
("	local feet, look = r.Position - Vector3.new(0, 2.6, 0), r.CFrame.LookVector\n","""	local feet, look = r.Position - Vector3.new(0, 2.6, 0), r.CFrame.LookVector
	if y.homura then -- 紅蓮：弧から炎が剥がれて走る。締めは、地が割れて火の柱が前へ
		Homura.wave(r.CFrame * CFrame.new(0, 0.5, 0.4), arc[1], arc[2] * k, arc[3] * (on and 1.2 or 1), y.life + 0.05, arc[4], (s.last or heavy) and 1.35 or 1, feet.Y)
		if s.last then Homura.split(r.Position + look * 1.2, look, on and 4.6 or 3.4, on and 1.2 or 1); Fx.sound("honoo_wareru", r, 0.8); Fx.hit(0.6) end
	end
"""),
('	hana[key] = Fx.hana(d, 1.9','	if blade == "guren" then hana[key] = Homura.scar(d, C.arts.yakedo[2]); Fx.sound("yakedo", d, 0.45) return end -- 紅蓮：溶けた傷が残る\n	hana[key] = Fx.hana(d, 1.9'),
("shirasawari = Shoji.grab }","shirasawari = Shoji.grab, guren = Homura.erupt }"))
ed('client/Styles.luau',('St.hatsuhi = {','''St.guren = {
	guard = "guren_guard", color = rgb(255, 120, 40), ink = rgb(16, 8, 8), core = rgb(255, 224, 150), hot = rgb(255, 96, 28), deep = rgb(150, 20, 8), life = 0.30, motes = "ember", tex = "fx_sl_guren", homura = true,
	arc = { guren_1 = { 55, 6.8, 3.4, true, 0.24 }, guren_2 = { -16, 7.0, 3.4, false, 0.27 }, guren_3 = { 66, 7.2, 3.6, false, 0.33 }, guren_4 = { 80, 8.8, 4.4, true, 0.53 } }, heavy = { 14, 9.8, 3.8, false, 0.99 },
	swing = { "swing_guren", 0.95, 1.0 }, cut = { 1.05, 0.92 }, stamp = 1.2,
	ougi = { rise = 1.30, turn = 2.2, near = 2.5, clips = { { "guren_1", 0.30 }, { "guren_2", 0.33 }, { "guren_3", 0.38 } }, speed = 2.4, last = { "guren_4", 0.56, 0.85, 2.7 } },
}
St.hatsuhi = {'''),("hatsuhi = 12, pc = 0 }","hatsuhi = 12, guren = -44, pc = 0 }"))
ed('client/Sounds.luau',("	swing_hatsuhi = {","""	swing_guren = { { swish, 0.68, 0.80, 0.94 }, { { 9119749641, 9119750029 }, 0.55, 0.62, 0.76 }, { { 9120833128, 9118639262 }, 0.12, 0.7, 0.85 } }, -- 重い風と、燃え上がる息
	honoo_wareru = { { boom, 0.6, 0.72, 0.86 }, { { 9118582938, 9118583900 }, 0.6, 0.62, 0.76 }, { { 9119749641, 9119750029 }, 0.8, 0.55, 0.68, 0.05 } }, -- 地が割れて、火が走る
	honoo_hashiru = { { { 9119749641, 9119750029 }, 0.8, 0.95, 1.15 }, { swish, 0.35, 0.7, 0.85 } }, -- 炎が飛ぶ
	honoo_fuku = { { boom, 0.7, 0.8, 0.95 }, { { 9119749641, 9119750029 }, 1.0, 0.5, 0.62 }, { { 9118586481, 9118586609 }, 0.5, 0.7, 0.85, 0.04 } }, -- 火の柱が噴く
	yakedo = { { { 9119749641, 9119750029 }, 0.35, 1.5, 1.8 } }, -- 傷が、溶ける
	swing_hatsuhi = {"""))
ed('client/Trial.luau',(', hatsuhi = "大獅子が',', guren = "鬼の腕が地を割って生え、太刀に合わせて叩き、裂く", hatsuhi = "大獅子が'),("shirasawari = true } -- 斬った","shirasawari = true, guren = true } -- 斬った"))
B=open('server/Main.server.luau').read(); a=re.search(r'shirasawari = C\.arts\.kage',B).group(0); ed('server/Main.server.luau',(a,a+', guren = C.arts.yakedo'))
ed('../tests/run.luau',('id == "hatsuhi" or id == "hyoka"','id == "hatsuhi" or id == "guren" or id == "hyoka"'))
s=open('../tests/sim.luau').read(); a='"kyubi", "hatsuhi", "pc" }'; assert s.count(a)==2; open('../tests/sim.luau','w').write(s.replace(a,'"kyubi", "guren", "hatsuhi", "pc" }'))
s=open('client/Blaze.luau').read()
ed('client/Blaze.luau',("local HOT, CORE, DEEP =","local Guren = require(script.Parent:WaitForChild(\"Guren\")) :: any\nlocal HOT, CORE, DEEP ="),
("function Blaze.new(id: string, size: number): any\n","function Blaze.new(id: string, size: number): any\n	local red = id == \"guren\" -- 紅蓮：裂けて燃える赤い炎。九つ火より低く、刃のひびから漏れる\n	local HOT, CORE, DEEP = red and Guren.HOT or HOT, red and Guren.CORE or CORE, red and Guren.DEEP or DEEP\n"),
("		local f = Aura.flame()\n		local z = (0.30","		local f = red and Guren.flame(1) or Aura.flame()\n		local z = (red and 0.86 or 1) * (0.30"),
("		f.Color = ColorSequence","		if not red then f.Color = ColorSequence"),("ColorSequenceKeypoint.new(1, DEEP) })\n		f.Life","ColorSequenceKeypoint.new(1, DEEP) }) end\n		f.Life"))
ed('client/Puppet.luau',('if id == "kyubi" then self.blaze','if id == "kyubi" or id == "guren" then self.blaze'))

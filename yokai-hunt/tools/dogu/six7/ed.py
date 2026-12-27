"""無縁・白障の組み込み（当ててあるので二度と走らせない）"""
import re,os
os.chdir('/home/user/sakuapp/yokai-hunt/rbx/src')
def ed(p,*rs):
    s=open(p).read()
    for a,b in rs:
        assert s.count(a)==1,(p,s.count(a),a[:90]); s=s.replace(a,b)
    open(p,'w').write(s)
ed('client/Waza.luau',("\nreturn Waza","\nWaza.ground = ground\nreturn Waza"))
ed('client/Fx.luau',("function Fx.ring(p: Vector3, r: number, sec: number)","""-- 地から生える肋骨。p: 根元, inward: 先の向く方, h: 高さ(stud), k: 太さの割合。set(倒れる角, せり上がり 0〜1)
function Fx.rib(p: Vector3, inward: Vector3, h: number, k: number): any
	local o = bit("Rib") or bit("Claw") or Fx.spot(p)
	o.Anchored, o.CanCollide, o.CanQuery, o.CastShadow, o.Transparency = true, false, false, false, 0
	o.Size = Vector3.new(0.137 * k, 1.13, 0.609) * h
	local base = CFrame.lookAt(p, p + Vector3.new(inward.X, 0, inward.Z))
	local r: any = { o = o }
	function r.set(lean: number, up: number) o.CFrame = base * CFrame.new(0, -1.05 * h * (1 - up), 0) * CFrame.Angles(-lean, 0, 0) * CFrame.new(0, 0.437 * h, -0.19 * h) end
	r.set(0, 0)
	o.Parent = holder
	Debris:AddItem(o, 14)
	return r
end
function Fx.ring(p: Vector3, r: number, sec: number)"""))
ed('server/World.luau',('	table.insert(need, "tsume") -- 八握の、岩の爪\n','	table.insert(need, "tsume") -- 八握の、岩の爪\n	table.insert(need, "abara") -- 無縁の、肋骨\n'),
("	debris.Parent = models\n","""	for _, p in got.abara and got.abara:GetDescendants() or {} do
		if p:IsA("MeshPart") then local q = p:Clone(); skin(q, "abara"); q.Name, q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = "Rib", true, false, false, false, false; q.Parent = debris; break end
	end
	debris.Parent = models
"""))
ed('shared/Config.luau',('	hatsuhi = { name = "初日の出"','	muen = { name = "骨塚", at = { 0.42, 0.62, 0.82, 1.02, 1.22, 1.42, 2.60 }, dmg = 60, last = 384, free = 3.6, wide = 1.55 },\n	shirasawari = { name = "開かずの間", at = { 0.46, 0.60, 0.74, 0.88, 1.02, 1.16, 1.30, 2.70 }, dmg = 52, last = 372, free = 3.7, wide = 1.5 },\n	hatsuhi = { name = "初日の出"'),
("jiware = { 8, 7, 0, 35, 2.6, 0 }","jiware = { 8, 7, 0, 35, 2.6, 0 }, onibi = { 8, 7, 0, 38, 2.6, 0 }, kage = { 8, 7, 0, 36, 2.6, 0 }"),
('	hatsuhi = { name = "連獅子"','	muen = { name = "野辺送り", sec = 10, dmg = 1.25, speed = 1.2, tsubaki = 2, hand = { 26, 5, 0.38 } },\n	shirasawari = { name = "影障子", sec = 10, dmg = 1.15, speed = 1.4, tsubaki = 2, hand = { 20, 5, 0.38 } },\n	hatsuhi = { name = "連獅子"'),
("	hatsuhi = { { 28, 2,","	muen = { { 42, 4, 2.0, 0.40, 0.58, 0.66, 0.90, 1.95 }, { 44, 5, 2.2, 0.45, 0.63, 0.72, 0.96, 2.05 }, { 73, 8, 3.8, 0.57, 0.76, 1.02, 1.20, 2.05, true } },\n	shirasawari = { { 27, 2, 1.5, 0.22, 0.42, 0.48, 0.70, 1.8 }, { 27, 2, 1.5, 0.20, 0.41, 0.48, 0.68, 1.8 }, { 30, 3, 1.7, 0.26, 0.46, 0.52, 0.74, 1.85 }, { 54, 4, 3.0, 0.32, 0.52, 0.74, 0.90, 1.8 } },\n	hatsuhi = { { 28, 2,"))
ed('shared/Forge.luau',('	-- gift: 打つのではなく','''	shirasawari = { name = "白障", from = "手障子", atk = 119, post = 106, gain = 118, speed = 110, len = 0.80, main = "san", line = "向こうで、誰かが手をついている。", trait = "斬った所に障子が浮かび、溜め斬りで影の手が一度に伸びる", cost = { san = 6, tegata = 4, kubinuno = 3, tama = 16 } },
	muen = { name = "無縁", from = "がしゃどくろ", atk = 130, post = 140, gain = 98, speed = 92, len = 0.79, main = "kukuri", line = "弔う者のない骨が、寄り合って立つ。", trait = "斬った所に鬼火が残り、溜め斬りで肋骨が閉じる", cost = { kukuri = 6, okuba = 2, aotama = 2, tama = 20 } },
	-- gift: 打つのではなく'''),('"hyoka", "wadachi", "yuibi",','"hyoka", "wadachi", "shirasawari", "muen", "yuibi",'))
ed('shared/Buff.luau',('	pc = { "gain"','	shirasawari = { "speed", "parry", "gain" },\n	muen = { "atk", "post", "steady" },\n	pc = { "gain"'))
ed('server/Main.server.luau',("yatsuka = C.arts.jiware }","yatsuka = C.arts.jiware, muen = C.arts.onibi, shirasawari = C.arts.kage }"))
ed('client/Swing.luau',('\nlocal Waza = require(script.Parent:WaitForChild("Waza")) :: any','\nlocal Waza = require(script.Parent:WaitForChild("Waza")) :: any\nlocal Abara, Shoji = require(script.Parent:WaitForChild("Abara")) :: any, require(script.Parent:WaitForChild("Shoji")) :: any'),
("	hana[key] = Fx.hana(d, 1.9","	if blade == \"muen\" then hana[key] = Abara.fire(d, C.arts.onibi[2]); Fx.sound(\"soul\", d, 0.25, 1.5) return end -- 無縁：鬼火が残る\n	if blade == \"shirasawari\" then hana[key] = Shoji.mark(d, C.arts.kage[2]); Fx.sound(\"te_tataku\", d, 0.5) return end -- 白障：障子が浮かび、手の影が映る\n	hana[key] = Fx.hana(d, 1.9"),
('	if to and (blade == "wadachi" or blade == "yatsuka") then -- 轍・八握','	local bite = REEL[blade or ""]\n	if to and bite then -- 轍・八握・無縁・白障'),
('(blade == "wadachi" and Waza.roll or Waza.thrust)(','bite('),
("-- 咲いた椿が砕ける。all:","local REEL: { [string]: any } = { wadachi = Waza.roll, yatsuka = Waza.thrust, muen = Abara.bite, shirasawari = Shoji.grab }\n-- 咲いた椿が砕ける。all:"),
('wadachi = "oboro",','wadachi = "oboro", muen = "gashadokuro", shirasawari = "teshoji",'))
s=open('client/Spirit.luau').read(); m=re.search(r'\nlocal Waza = .*',s).group(0)
ed('client/Spirit.luau',(m,m+'\nlocal Abara, Shoji = require(script.Parent:WaitForChild("Abara")) :: any, require(script.Parent:WaitForChild("Shoji")) :: any\nlocal TREAD: { [string]: any } = { tread = Waza.tread, stab = Waza.stab, march = Abara.march }'),
('	pc = { who = "airobo"','''	muen = { who = "gashadokuro", n = 1, size = 1.15, idle = "idle", wake = { "roar", 0.5, 1.25 }, fill = { 24, 96, 98, 0.70 }, smoke = 4, hit = 0.38, tread = "march", foot = { "walk", "walk", 1.8, 5.2, 5, 1.8 }, -- 横に並び、手を叩きつけ、薙ぎ、喰らいつく
		home = function(_, _) return Vector3.new(-2.35, 0, 0.45) end, rise = Vector3.new(0, -1.6, 0.4), at = { { "sweep", 1.24, 1.9, 0.9, 0.5 }, { "bite", 1.02, 1.8, 0.8, 0.4 }, { "slam", 1.25, 1.9, 1.1, 0.6 } } },
	pc = { who = "airobo"'''),
("			(Waza :: any)[d.tread](Vector3","			TREAD[d.tread](Vector3"),
('	pc = { "slash", 1.81','	muen = { "slam", 1.25, 3.1, "HandR", 0, 180 }, -- 見上げるがしゃどくろが、両の手で叩き潰す\n	pc = { "slash", 1.81'),
('	Toro.strike(key, step, last)','	Toro.strike(key, step, last); Shoji.strike(key, step, last)'),
('	Toro.follow(key, on and blade == "yuibi", cf, dt)\n	if blade == "yuibi" then return end','	Toro.follow(key, on and blade == "yuibi", cf, dt); Shoji.follow(key, on and blade == "shirasawari", cf, dt)\n	if blade == "yuibi" or blade == "shirasawari" then return end'),
('Toro.hide(key, sec or 1.5)','Toro.hide(key, sec or 1.5); Shoji.hide(key, sec or 1.5)'),('Toro.drop(key);','Toro.drop(key); Shoji.drop(key);'))
ed('client/Styles.luau',('-- 細い弧に、糸でつないだ灯りが並ぶ。','''-- 背骨の弧。棘突起が内へ並び、継ぎ目から鬼火が漏れる
St.muen = {
	guard = "muen_guard", color = rgb(150, 236, 224), ink = rgb(10, 16, 18), core = rgb(230, 255, 248), hot = rgb(60, 226, 216), deep = rgb(12, 74, 82), life = 0.32, motes = "foxfire", tex = "fx_sl_muen",
	arc = { muen_1 = { -55, 7.4, 3.8, false, 0.42 }, muen_2 = { 14, 8.4, 3.8, true, 0.48 }, muen_3 = { 80, 9.4, 4.6, true, 0.61 } }, heavy = { 14, 10.2, 4.0, false, 0.99 },
	swing = { "swing_muen", 0.95, 0.9 }, cut = { 1.05, 0.86 },
	ougi = { rise = 1.05, turn = 2.3, near = 2.6, clips = { { "muen_1", 0.46 }, { "muen_2", 0.53 } }, speed = 2.6, last = { "muen_3", 0.65, 0.9, 2.7 } },
}
-- 障子の弧。桟が弧に沿って走り、破れた紙から灯りが射す
St.shirasawari = {
	guard = "shirasawari_guard", color = rgb(255, 214, 148), ink = rgb(16, 12, 12), core = rgb(255, 246, 224), hot = rgb(255, 184, 96), deep = rgb(96, 50, 18), life = 0.28, motes = "paper", tex = "fx_sl_shirasawari",
	arc = { shirasawari_1 = { -46, 6.6, 3.0, true, 0.24 }, shirasawari_2 = { 6, 6.8, 3.0, false, 0.22 }, shirasawari_3 = { 55, 6.8, 3.0, true, 0.28 }, shirasawari_4 = { 0, 8.4, 1.8, true, 0.34, thrust = 3.4 } }, heavy = { 14, 9.2, 3.2, false, 0.99 },
	swing = { "swing_shirasawari", 0.85, 1.0 }, cut = { 0.95, 1.05 },
	ougi = { rise = 0.95, turn = 2.0, near = 2.4, clips = { { "shirasawari_1", 0.32 }, { "shirasawari_2", 0.31 }, { "shirasawari_3", 0.34 } }, speed = 2.5, last = { "shirasawari_2", 0.31, 0.7, 2.6 } },
}
-- 細い弧に、糸でつないだ灯りが並ぶ。'''),("yatsuka = -62, hatsuhi","yatsuka = -62, muen = 66, shirasawari = -16, hatsuhi"))
ed('client/Sounds.luau',("	swing_yuibi = {",'''	swing_muen = { { { 9119752176, 9119751240, 9119751891 }, 0.85, 0.66, 0.78 }, { { "bones" }, 0.32, 0.9, 1.1 }, { { 9119749641, 9119750029 }, 0.25, 0.8, 0.95 } }, -- 重い風と、鳴る骨と、鬼火の息
	swing_shirasawari = { { swish, 0.66, 1.0, 1.15 }, { { 9125724621, 9117624959 }, 0.22, 1.1, 1.3 } }, -- 薄い風と、紙の鳴り
	hone_haeru = { { { "bones" }, 0.8, 0.8, 0.95 }, { dirt, 0.5, 0.75, 0.9 }, { { "crack" }, 0.35, 0.8, 0.95 } }, -- 骨が地を割って生える
	hone_kamu = { { { "bones" }, 1.0, 0.6, 0.72 }, { { "slam" }, 0.6, 0.9, 1.05 }, { { 9118582938, 9118583900 }, 0.6, 0.75, 0.9 } }, -- 肋が閉じる
	shoji_shimaru = { { { "creak" }, 0.5, 1.2, 1.4 }, { { 9120728815, 9120729007, 9120729339 }, 0.7, 1.0, 1.2, 0.1 }, { boom, 0.25, 1.3, 1.5, 0.22 } }, -- 障子が滑って、閉まる
	shoji_yaburu = { { { 9113836687, 9113836859, 9113837029, 9113827551 }, 0.95, 0.9, 1.1 }, { { 9125724621, 9117624959 }, 0.6, 0.8, 1.0 }, { { 9120728815, 9120729007, 9120729339 }, 0.35, 1.2, 1.4 } }, -- 紙が破れ、桟が折れる
	te_tataku = { { { 9113836687, 9113836859, 9113837029 }, 0.4, 0.6, 0.75 }, { boom, 0.2, 1.4, 1.7 } }, -- 向こうから、手が紙を打つ
	te_nobiru = { { swish, 0.6, 0.55, 0.68 }, { { "creak" }, 0.3, 0.7, 0.85 } }, -- 腕が伸びる
	te_tsukamu = { { boom, 0.5, 1.0, 1.15 }, { { 9113836687, 9113836859, 9113837029 }, 0.5, 0.6, 0.75 } }, -- つかむ
	swing_yuibi = {'''))
G='client/Grand.luau'
ed(G,('\nlocal Waza = require(script.Parent:WaitForChild("Waza")) :: any','\nlocal Waza = require(script.Parent:WaitForChild("Waza")) :: any\nlocal Abara, Shoji = require(script.Parent:WaitForChild("Abara")) :: any, require(script.Parent:WaitForChild("Shoji")) :: any'),
('	if q.blade == "yatsuka" then q.ware','	if q.blade == "shirasawari" and q.mid then to(0.3, -0.30, 0.24, -0.20, Color3.fromRGB(236, 206, 172), 0.3); q.big = Shoji.room(q.mid) return end -- 四方の障子が閉まり、手の影が増えていく\n	if q.blade == "muen" then q.ware = {}; to(0.3, -0.40, 0.26, -0.16, Color3.fromRGB(176, 224, 218), 0.3) end -- 青ざめた夜に、肋骨が一組ずつ立つ\n	if q.blade == "yatsuka" then q.ware'),
("table.insert(q.ware, Waza.split(q.mid, n))","table.insert(q.ware, (q.blade == \"muen\" and Abara.pair or Waza.split)(q.mid, n))"),
("	local dir = cam.RightVector * math.cos(a)","	if q.big and q.big.hand then q.big.hand(n) end\n	local dir = cam.RightVector * math.cos(a)"),
('elseif q.blade == "hatsuhi" then to(0.16,','elseif q.blade == "shirasawari" then to(0.16, -0.75, 0.42, -0.30, WHITE:Lerp(q.y.hot, 0.10), 0.1) elseif q.blade == "hatsuhi" then to(0.16,'),
("	yuibi = function(q, low, f)",'''	muen = function(q, low, f) -- 立っていた肋骨が、いちどに閉じて噛み砕き、弔われた火が昇る
		for _, h in q.ware or {} do if h.shut then h.shut() end end
		for i = 0, 2 do Fx.hoop(low + Vector3.new(0, 0.4 + i * 0.8, 0), 2, 34 - i * 8, 0.85, 1.3 - i * 0.3, i == 1 and q.y.core or q.y.hot) end
		Fx.geyser(low, 1.9, q.y.core, q.y.hot); Fx.rocks(low, 16, 1.3); Fx.motes("foxfire", q.mid, Vector3.yAxis, 6); Fx.dust(low, 3)
		around(8, 8, function(d, i) task.delay(0.05 + i * 0.025, function() if not q.off then Fx.geyser(low + d, 0.9, q.y.hot, q.y.deep) end end) end)
		for i = 0, 3 do Fx.fissure(low, CFrame.Angles(0, i * math.pi / 2 + 0.5, 0):VectorToWorldSpace(f), 4 * 3.2, 46) end
		Fx.sound("hone_kamu", nil, 1, 0.62); Fx.sound("v_gashadokuro", nil, 0.7, 0.8)
		Abara.boom(low, function() return q.off == true end)
	end,
	shirasawari = function(q, low, f) -- 灯りが戻った時には、間ごと斬れている
		local side = f:Cross(Vector3.yAxis)
		Fx.streak(q.mid - side * 46 - Vector3.new(0, 7, 0), q.mid + side * 46 + Vector3.new(0, 7, 0), 2.4, q.y.core, 0.55); Fx.streak(q.mid - side * 46 - Vector3.new(0, 7, 0), q.mid + side * 46 + Vector3.new(0, 7, 0), 5.5, q.y.hot, 0.36)
		for i = 0, 1 do Fx.hoop(q.mid + Vector3.new(0, i * 1.2 - 0.6, 0), 2, 30 - i * 8, 0.75, 1.2 - i * 0.3, i == 1 and q.y.core or q.y.hot) end
		for i = 0, 3 do task.delay(i * 0.07, function() if not q.off then Fx.papers(low + Vector3.new(0, 1 + i * 2, 0), 26); Fx.motes("paper", q.mid, Vector3.yAxis, 3) end end) end
		Fx.motes("ember", q.mid, Vector3.yAxis, 2)
		Fx.sound("te_tsukamu", nil, 0.9, 0.7)
		Shoji.away(low, function() return q.off == true end)
	end,
	yuibi = function(q, low, f)'''))
T='client/Trial.luau'
ed(T,('yatsuka = "土蜘蛛が','muen = "がしゃどくろが横に立ち、肋骨が太刀を追って閉じる", shirasawari = "背に障子が立ち並び、影の手が太刀に合わせて伸びる", yatsuka = "土蜘蛛が'),("wadachi = true, yatsuka = true }","wadachi = true, yatsuka = true, muen = true, shirasawari = true }"))
ed('../tests/run.luau',('or id == "wadachi")','or id == "wadachi" or id == "muen" or id == "shirasawari")'))
s=open('../tests/sim.luau').read(); a='"wadachi", "yuibi"'; assert s.count(a)==2; open('../tests/sim.luau','w').write(s.replace(a,'"wadachi", "shirasawari", "muen", "yuibi"'))
ed('shared/Ruby.luau',('八握脛=やつかはぎ','無縁=むえん 白障=しらさわり 骨塚=ほねづか 野辺送り=のべおく 開かずの間=あ,ま 影障子=かげしょうじ 弔う者=とむら,もの 寄り合って=よ,あ 誰か=だれ 向こうで=む 鬼火が残り=おにび,のこ 鬼火=おにび 肋骨が閉じ=ろっこつ,と 肋骨=ろっこつ 障子が浮かび=しょうじ,う 影の手=かげ,て 立ち並び=た,なら 八握脛=やつかはぎ'))
os.chdir('../..')
s=open('tools/styles.py').read()
def r(a,b):
    global s; assert s.count(a)==1,(s.count(a),a[:60]); s=s.replace(a,b)
r("CUT = dict(wadachi_1=.54","CUT = dict(muen_1=.60, muen_2=.66, shirasawari_1=.46, shirasawari_2=.46, shirasawari_3=.50, wadachi_1=.54")
i=s.index("    return C\n",s.index("chain('yatsuka'"))
s=s[:i]+"""    # 無縁：背丈ほどの大太刀を、左の肩の前へ立てて担ぐ。袈裟、体ごと一回転、最後は跳んで叩き潰す
    g = guard('muen', stance(B, g0, (30, -92, 34), (.34, .16, .93), 1, 34, 1.40, 4, 2, 10), 3.4, 2.1, 1.5)
    chain('muen', g, [(cast(True, .30, .94, KESA2, -28, 1, 12, 1.42, 40, 40, (-10, 26)), .22), (cast(False, .32, 1.06, [(t*1.4, g_, d) for t, g_, d in SIDE], 22, 1, 9, 1.40, 40, 58, (4, 14), turn=(.03, .60)), .2), (cast(False, .54, 1.46, FALL, 10, 1, 16, 1.46, 56, 64, (-30, 46), kind=1, by=UP), .24)], 1.45)
    # 白障：障子の前に立つように足をそろえ、切先を静かに落とす。掬い、払い、袈裟、最後は紙を突き破るように深く突く
    g = guard('shirasawari', stance(B, g0, (-12, -108, -70), (.10, -.72, -.69), 1, 2, 1.0, -1, 0, -6), 4.6, 1.4, .9)
    chain('shirasawari', g, [(cast(False, .15, .60, RAKE2, -18, 0, 3, 1.12, 12, 28, (8, -4)), .15), (cast(True, .16, .60, SIDE2, -24, 0, 3, 1.12, 10, 28, (-2, 8)), .16), (cast(False, .17, .62, KESA, 22, 1, 4, 1.18, 14, 34, (-6, 12)), .16), (cast(False, .30, 1.10, STAB, 30, 0, 10, 1.44, 48, 66, (-4, 14)), .2)], 1.2)
"""+s[i:]
open('tools/styles.py','w').write(s)

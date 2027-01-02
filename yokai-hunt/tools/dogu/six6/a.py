import re
R='/home/user/sakuapp/yokai-hunt/'
def F(p):
    q=R+p; t=[open(q).read()]
    def r(o,n,c=1):
        k=t[0].count(o); assert k==c,(p,k,o[:90]); t[0]=t[0].replace(o,n)
    r.save=lambda: open(q,'w').write(t[0]); r.t=t; return r
r=F('rbx/src/shared/Stage.luau')
r('Stage.last = 5','Stage.last = 6'); r('"itonoie", "shiranuga" }','"itonoie", "shiranuga", "uranosato" }')
r('{ "第五章　知らぬが花", "灯籠の花街" } }\nStage.next','{ "第五章　知らぬが花", "灯籠の花街" }, { "第六章　裏ノ里", "名の無い里" } }\nStage.next')
r('{ "第六章　裏ノ里", "名の無い里" } }\nStage.going','{ "第六章　裏ノ里", "名の無い里" }, { "第七章　覚えていた村", "忘れ浜" } }\nStage.going')
r('"蚕の谷へ", "花街へ" }','"蚕の谷へ", "花街へ", "裏ノ里へ" }'); r('"load_silk", "load_hana" }','"load_silk", "load_hana", "load_ura" }')
r('{ "chochin", "shamisen", "oboro", "honeonna" } }','{ "chochin", "shamisen", "oboro", "honeonna" }, { "nunobito", "teshoji", "yanushi", "gashadokuro" } }')
r('"jorogumo", "honeonna" }\nStage.soul','"jorogumo", "honeonna", "gashadokuro" }\nStage.soul'); r('"お絹", "志乃" }','"お絹", "志乃", "名の無い人々" }')
r('''purge = { 0, 90 },
	gates = {},
} } :: { any }''','''purge = { 0, 90 },
	gates = {},
}, {
	start = { 0, -230.6 }, sato = { 0, -218 }, ura = { -1, -205 }, door = { 0, -190 }, zen = { 0, -131 }, rise = { 0, -113 }, nuke = { 0, -111 }, rooms = { 0, -70.4 }, rouka = { 0, -36 }, nushi = { 0, 19.6 }, kane = { 0, 21 }, hole = { 0, 21 }, name = { 0, 95 }, last = { 0, 95 }, down = { 0, 96 }, boss = { 0, 95 }, purge = { 0, 95 },
	gates = {},
} } :: { any }'''); r.save()
r=F('rbx/src/shared/Set.luau')
r('function Set.kits(ch: number): { string } return','function Set.kits(ch: number): { string } if ch == 6 then return { "arena", "path", "village", "stage6" } end return')
r('{ "shino", "banto" } }','{ "shino", "banto" }, { "hatsu", "tsuzuri" } }')
r('''	if ch > 1 then local d''','''	if ch == 6 then -- 裏ノ里：里の家並みを借りて組む
		local V, d = require(Shared.Village) :: any, require(Shared.Stage6) :: any
		local sets = table.clone(V.set)
		for k, v in d.set do sets[k] = v end
		return { mesh = Set.mesh({ V, d }), list = d.list, sets = sets }
	end
	if ch > 1 then local d''')
r('''-- 霧の無い夜。朱の灯りと、雪
}''','''-- 霧の無い夜。朱の灯りと、雪
	{ 0.44, Color3.fromRGB(52, 58, 62), Color3.fromRGB(26, 30, 34), 0.2, 0.55, Color3.fromRGB(34, 36, 39), Color3.fromRGB(46, 54, 62) }, -- 灯りの届く所しか見えない、裏の里
}'''); r.save()
r=F('rbx/src/server/World.luau')
r('"oboro", "honeonna", "shishi"','"oboro", "honeonna", "nunobito", "teshoji", "yanushi", "gashadokuro", "shishi"')
r('"OchiPlank", "OchiShoji" }','"OchiPlank", "OchiShoji", "Te6Plank", "Te6Glow", "Te6Tetsu6", "Te6Shu", "Te6Bronze", "Te6Hada6", "Te6Sode6", "Gando6Plank", "Gando6Glow", "Gando6Tetsu6", "Gando6Shu", "Gando6Bronze" }')
r.save()
r=F('tools/rbx_upload.py'); r("'kaihatsu_hair', 'musume_hair')","'kaihatsu_hair', 'musume_hair', 'nuno6')"); r("('hana', 'jpg'), ('sando', 'jpg')","('hana', 'jpg'), ('ura', 'jpg'), ('sando', 'jpg')"); r("('text3', 'png'))","('text3', 'png'), ('text4', 'png'))"); r.save()
r=F('rbx/src/first/Loading.client.luau'); r('shiranuga = "hana", raid','shiranuga = "hana", uranosato = "ura", raid'); r.save()
r=F('rbx/src/client/Fx.luau'); r('''	if Stage.n == Stage.raid then return "step_snow" end''','''	if Stage.n == 6 then return y > -60 and y < 17.6 and "step_wood" or "step" end
	if Stage.n == Stage.raid then return "step_snow" end'''); r.save()
r=F('rbx/src/shared/Config.luau')
r('''	-- 絡新婦の影：天井から''','''	-- 裏ノ里。布で顔を巻かれた者・障子の格子から手を伸ばす者・家を背負った主・名も無く埋められた者たちの骨
	nunobito = { name = "布人", hp = 250, body = 0.36, move = "run", v = 1.9, near = 1.9, gain = 10, flinch = 80, low = "Hips",
		attacks = {
			{ clip = "swipe", speed = 1, lock = 0.55, stop = 1.45, range = { 0, 2.6 }, w = 3, hits = { { kind = "arc", from = 0.70, to = 0.86, r = 2.3, ang = 75, dmg = 10, parry = true } } },
			{ clip = "grab", speed = 1, lock = 0.60, stop = 1.7, range = { 1.4, 3.6 }, v = 2.6, delay = 0.60, dur = 0.36, w = 2, hits = { { kind = "arc", from = 0.80, to = 0.96, r = 2.1, ang = 50, dmg = 9, bind = 1.0, parry = true } } },
		} },
	teshoji = { name = "手障子", hp = 330, body = 0.52, move = "walk", v = 1.5, near = 2.1, gain = 12, flinch = 120, low = "Hips",
		attacks = {
			{ clip = "reach", speed = 1, lock = 0.60, stop = 1.8, range = { 0, 3.8 }, w = 3, hits = { { kind = "arc", from = 0.82, to = 1.02, r = 3.2, ang = 50, dmg = 11, parry = true } } },
			{ clip = "slam", speed = 1, lock = 0.70, stop = 2.4, range = { 0, 2.8 }, w = 2, hits = { { kind = "arc", from = 1.00, to = 1.12, r = 2.6, ang = 60, dmg = 14, slam = 0.8 } } },
		} },
	yanushi = { name = "家主", hp = 3300, body = 1.05, move = "walk", v = 1.7, near = 2.9, gain = 50, flinch = 700, big = true, mid = true, low = "Hips", area = { 0, 27, 6.8 }, react = { hit = { "hit", 1.0, 1 }, parry = { "kneel", 3.2, 1.0 } },
		attacks = {
			{ clip = "smash", speed = 1, lock = 0.85, stop = 2.8, range = { 0, 3.8 }, w = 4, hits = { { kind = "arc", from = 1.24, to = 1.38, r = 3.1, ang = 45, dmg = 17, slam = 1.5, parry = true } } },
			{ clip = "sweep", speed = 1, lock = 0.70, stop = 2.5, range = { 0, 3.8 }, w = 3, hits = { { kind = "arc", from = 1.08, to = 1.34, r = 3.2, ang = 95, dmg = 14, parry = true } } },
			{ clip = "stomp", speed = 1, lock = 0.60, stop = 2.2, range = { 0, 5.0 }, w = 2, hits = { { kind = "ring", from = 1.12, to = 1.64, r = 4.6, speed = 10.5, dmg = 12, slam = 1.6 } } },
		} },
	gashadokuro = { name = "がしゃどくろ", hp = 7600, body = 1.10, move = "walk", v = 1.8, near = 3.0, gain = 84, flinch = 1e9, big = true, boss = true, born = "rise", bornSec = 4.0, low = "Hips", area = { 0, 108, 15.2 }, react = { parry = { "hit", 1.1, 1 }, kneel = { "kneel", 3.6, 0.95 } },
		attacks = {
			{ clip = "slam", speed = 1, lock = 0.85, stop = 2.6, range = { 0, 4.2 }, w = 4, hits = { { kind = "arc", from = 1.20, to = 1.34, r = 3.4, ang = 45, dmg = 18, slam = 1.8, parry = true } } },
			{ clip = "sweep", speed = 1, lock = 0.70, stop = 2.6, range = { 0, 4.0 }, w = 3, hits = { { kind = "arc", from = 1.10, to = 1.44, r = 3.3, ang = 100, dmg = 15, parry = true } } },
			{ clip = "bite", speed = 1, lock = 0.65, stop = 2.1, range = { 0, 3.6 }, w = 3, hits = { { kind = "arc", from = 0.96, to = 1.12, r = 3.2, ang = 50, dmg = 16, parry = true } } },
			{ clip = "fire", speed = 1, lock = 1.10, stop = 3.2, range = { 2.2, 14 }, w = 3, souls = 1.4, hits = { { kind = "lines", from = 1.40, to = 1.90, n = 3, spread = 24, len = 10, speed = 20, width = 0.8, dmg = 11 }, { kind = "lines", from = 1.96, to = 2.46, n = 4, spread = 22, len = 10, speed = 20, width = 0.8, dmg = 11 } } },
			{ clip = "slam", speed = 1.25, lock = 0.95, stop = 2.6, range = { 0, 99 }, v = 6.0, delay = 0.45, dur = 0.75, w = 0, hits = { { kind = "arc", from = 1.20, to = 1.36, r = 3.6, ang = 60, dmg = 20, slam = 1.8, parry = true } } }, -- 闇の中で、動いた者へ
		} },
	-- 絡新婦の影：天井から''')
r('honeonna = { every = 20, sec = 8.5, v = 3.4, fall = 5.4 },','honeonna = { every = 20, sec = 8.5, v = 3.4, fall = 5.4 }, gashadokuro = { every = 24, warn = 1.5, sec = 3.6, move = 0.55, fall = 5.6 },')
r('oboro = 2.5, honeonna = 3.2 }','oboro = 2.5, honeonna = 3.2, yanushi = 2.5, gashadokuro = 3.4 }'); r.save()

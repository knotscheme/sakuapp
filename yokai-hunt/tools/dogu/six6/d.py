exec(open('/tmp/claude-0/s/610201669388/scratchpad/six6/a.py').read().split("r=F('rbx/src/shared/Stage.luau')")[0])
N='\\n'
r=F('rbx/src/client/Mobs.luau'); r('local RS, Http = game:GetService("ReplicatedStorage"), game:GetService("HttpService")','local RS, Http, Tween = game:GetService("ReplicatedStorage"), game:GetService("HttpService"), game:GetService("TweenService")'); r.save()
q=open(R+'rbx/src/client/Quest6.luau').read(); q=q.replace('Fx.sound("ember", nil, 0.4, 1)','Fx.sound("anvil", nil, 0.12, 0.8)').replace('Fx.sound("ma", nil, 0.7, 0.7)','Fx.sound("musou", nil, 0.3, 0.45)'); open(R+'rbx/src/client/Quest6.luau','w').write(q)
r=F('rbx/src/shared/Story.luau')
r('''"雪を、降らせ続けること" } },
		},
	},
}''','''"雪を、降らせ続けること" } },
		},
	},
	{
		blank = true, -- 名は、どこにも残っていない。三つとも白いまま閉じるのが、答え
		clues = {
			{ "ro", "熱い炉", "槌を置いたまま、誰もいない。" },
			{ "dango", "六本目の団子", "誰の分か、誰も知らない。" },
			{ "wan", "七つ目の椀", "飲まなければ、七人目にならない。" },
			{ "same", "違う座敷", "同じ部屋に、一つずつ欠けがある。" },
			{ "ana", "畳の下", "里の下に、もう一つ、底がある。" },
			{ "dochou", "土に埋もれた帳", "「数　書かず　名　問わず」。" },
		},
		note = {
			{ ask = "誰だったか", ok = 0, list = { "里の、先代の長", "山で迷った旅の者", "戦で死んだ侍たち", "墨を作る職人" } },
			{ ask = "誰が埋めたか", ok = 0, list = { "鬼になった木こり", "沼の村の世話役", "花街の者", "面の剣士" } },
			{ ask = "何を願っていたか", ok = 0, list = { "里を、滅ぼすこと", "腹いっぱい、食べること", "墓を、立派にすること", "生き返ること" } },
		},
	},
}'''); r.save()
r=F('rbx/src/shared/Letters.luau'); r('"fuda", "fumi" }','"fuda", "fumi", "sekijun", "dochou" }')
r('''\n} :: { [string]: any }
return L''','''
	sekijun = { ch = 6, name = "席順の紙", at = "裏ノ里　名の無い家", a = "上座より　七人\\n（どの名も　墨で塗られている）", b = "膳に着く者の、席順らしい。\\n七つの名が、すべて、塗りつぶされている。\\n六つの墨は、乾いて、ひびが入っている。\\n……七つ目だけが、まだ、濡れている。" },
	dochou = { ch = 6, name = "土に埋もれた帳", at = "裏ノ里　畳の下", a = "埋めた所　里の下\\n数　　　　書かず\\n名　　　　問わず", b = "後ろの頁も、その前の頁も、同じ三行。\\n年も、書かれていない。墨の濃さだけが、違う。\\n一度や二度の事では、ない。\\n……書こうとした跡が、一つも、無い。" },
} :: { [string]: any }
return L'''); r.save()
r=F('rbx/src/shared/Voice.luau')
V=[('nanashi20','「……これは、里じゃない。」'),('nanashi21','「食べない。……まだ、帰る所がある。」'),('nanashi22','「書けない。……名を、知らない。」'),('nanashi23','「忘れない。名は無くても、いた事は。」'),
('gasha1','「わたしたちは、だれでしたか。」'),('gasha2','「なまえを、かいて。」'),('gasha3','「……ひが、あたたかい。」'),('gasha4','「おぼえて、いて。」'),('yanushi1','「もう一膳、用意した。」'),
('hatsu1','「おや、早いね。団子、焼けたところだよ。」'),('hatsu2','「あんた、その手。……まっ黒だよ。」'),('tsuzuri1','「知っていましたよ。妖怪が、人だったことは。」'),('tsuzuri2','「人だと言えば、あなたは、斬れなくなる。」'),('tsuzuri3','「あなたが斬らなければ、里が、死にます。」'),('nanashi24','「……それでも、名を聞く。」')]
r('''	banto2 = {''','''	-- 六章
'''+''.join(f'	{k} = {{ "{t}", 3.0, 1 }},\n' for k,t in V)+'''	banto2 = {'''); r.save()
r=F('rbx/src/shared/Tale.luau')
r('''\n} :: { any }
-- 人物。''','''
	{ no = "六", name = "裏ノ里", need = 6, film = { 6, 6 }, left = "目が覚めても、手の墨は、落ちなかった。\\n懐に、鈴の付いた、赤い組紐。結んだ覚えは、ない。", pages = {
		{ v = "f1", t = "裏返る里", s = "帰り着いた里には、誰もいなかった。炉は熱く、団子は湯気を立てている。\\n半鐘を鳴らすと、灯りが消え、隣に、灯りを持つ手だけが、現れた。" },
		{ v = "f2", t = "七つ目の椀", s = "顔を布で巻かれた六人が、膳を囲んでいた。空いた席は、一つ。\\n椀の中身は、墨だった。名無しは、座り、そして、口を付けなかった。" },
		{ v = "f3", t = "畳の下", s = "里の下には、名も書かれず埋められた人々が、いた。\\n帳面の三つの欄に、書ける言葉は、無い。名無しは、白いまま、帳面を閉じた。" },
		{ v = "f4", t = "知っていた人", s = "骨は、名を返せないまま、火の前で、静かになった。\\n「人だと言えば、あなたは、斬れなくなる」\\n綴は、最初から、知っていた。" },
	} },
} :: { any }
-- 人物。''')
r('糸乃が、黙って、繕ってくれた。" } } }','糸乃が、黙って、繕ってくれた。" }, { 6, "裏の里から戻っても、手の墨が、落ちない。\\n懐には、覚えのない、鈴の付いた組紐。" } } }')
r('……あの家の、長女だった。" } } }','……あの家の、長女だった。" }, { 6, "朝になると、椀が一つ、多く洗ってある。\\n六本目の団子は、いつの間にか、無くなっている。" } } }')
r('''	{ name = "面の剣士",''','''	{ name = "綴", img = "mem_tsuzuri", role = "里の書記", of = { { 0, "妖怪の図鑑を記す、皮肉屋の書記。\\n帳面のことなら、何でも知っている。" }, { 6, "妖怪が人だったと、最初から知っていた。\\n言えば、名無しが斬れなくなる。だから、黙っていた。" } } },
	{ name = "灯りを持つ手", img = "book_hero", shade = true, role = "誰の手かは、分からない", of = { { 6, "裏ノ里で、ずっと、隣を照らしていた。\\n振り返っても、濡れた足あとが、あるだけだった。" } } },
	{ name = "面の剣士",'''); r.save()
r=F('rbx/src/shared/Yokai.luau'); r('"honeonna",','"honeonna", "nunobito", "teshoji", "yanushi", "gashadokuro",')
r('''	chochin = { name = "提灯お化け",''','''	nunobito = { name = "布人", yomi = "ぬのびと", line = "顔も名も、巻かれてしまった者", text = "裏の里に、大勢いる。顔を、墨の染みた布で巻かれている。\\n誰かに似ている気がするが、誰も、思い出せない。", hint = "腕を伸ばしてきたら、掴まれる前に見切る。囲まれないように、下がりながら斬る。",
		shots = {
			{ clip = "idle", sec = 2.0, from = { 0.8, 0.85, 1.7 }, to = { 0.55, 0.9, 1.4 }, sound = "rustle", fov = 42 },
			{ clip = "walk", sec = 1.6, from = { -1.8, 0.5, 2.2 }, to = { -1.3, 0.6, 2.0 }, go = 0.5, sound = "rustle", fov = 48 },
			{ clip = "grab", sec = 3.6, stop = 0.86, go = 0.5, was = 0.5, from = { 0.4, 0.75, 3.0 }, to = { 0.3, 0.8, 2.7 }, voice = true, fov = 46, turn = 14, name = true },
		} },
	teshoji = { name = "手障子", yomi = "てしょうじ", line = "破れ目から、手だけが帰ってくる", text = "閉めきられた座敷の、障子が化けたもの。\\n外へ出ようとした手の数だけ、腕がある。", hint = "手を大きく引いたら、まっすぐ伸びてくる。横へ避けて、桟を斬る。",
		shots = {
			{ clip = "idle", sec = 2.0, from = { 0.9, 0.6, 1.9 }, to = { 0.6, 0.7, 1.6 }, sound = "creak", fov = 42 },
			{ clip = "walk", sec = 1.5, from = { -1.8, 0.4, 2.2 }, to = { -1.3, 0.5, 2.0 }, go = 0.6, sound = "creak", fov = 48 },
			{ clip = "reach", sec = 3.6, stop = 0.95, go = 0.6, was = 0.6, from = { 0.5, 0.65, 3.1 }, to = { 0.4, 0.7, 2.8 }, voice = true, fov = 48, turn = 14, name = true },
		} },
	yanushi = { name = "家主", yomi = "やぬし", line = "家を、背負ったまま歩く者", text = "名の無い家の、主。家が潰れても、離れなかった。\\n客が来るたび、膳を、一つずつ増やしている。", hint = "足を踏み鳴らすと、床に波が走る。跳ぶか、離れる。腕を振り終えた時が、斬り時。",
		shots = {
			{ clip = "idle", sec = 2.0, from = { 0.8, 0.4, 1.9 }, to = { 0.6, 0.45, 1.6 }, sound = "creak", vol = 0.8, fov = 44 },
			{ clip = "walk", sec = 1.9, from = { -1.8, 0.3, 2.4 }, to = { -1.4, 0.35, 2.1 }, go = 0.6, sound = "oni_step", fov = 48 },
			{ clip = "roar", sec = 4.0, stop = 1.7, go = 0.6, was = 0.6, from = { 0.5, 0.35, 3.2 }, to = { 0.4, 0.4, 2.9 }, voice = true, fov = 54, turn = 14, name = true },
		} },
	gashadokuro = { name = "がしゃどくろ", yomi = "がしゃどくろ", line = "名を書かれなかった、大勢", text = "里の下に、名も残さず埋められた人々。\\n集まって、一つになって、まだ、名を呼ばれるのを待っている。", hint = "灯りが消えたら、動かない。動いた者の所へ、手が落ちる。じっと耐えれば、大きな隙ができる。",
		shots = {
			{ clip = "rise", sec = 3.4, from = { 0.9, 0.3, 2.6 }, to = { 0.6, 0.4, 2.3 }, sound = "slam", vol = 0.7, fov = 50 },
			{ clip = "roar", sec = 4.2, stop = 1.8, from = { 0.45, 0.35, 3.2 }, to = { 0.35, 0.4, 2.9 }, voice = true, fov = 56, turn = 12, name = true },
		} },
	chochin = { name = "提灯お化け",'''); r.save()
r=F('rbx/src/shared/Forge.luau')
r('	-- 催しの討伐だけの品（items6）','''	kubinuno = { name = "墨染みの布", from = "布人", icon = 91 }, kurotsume = { name = "黒い爪", from = "布人", icon = 92 }, tegata = { name = "手形の紙", from = "手障子", icon = 93 }, san = { name = "折れた桟", from = "手障子", icon = 94 }, nawa = { name = "荒縄", from = "家主", icon = 95 },
	hashira = { name = "焦げた柱", from = "家主", icon = 96 }, yarecho = { name = "破れ提灯", from = "家主", icon = 97 }, kukuri = { name = "縄巻きの骨", from = "がしゃどくろ", icon = 98 }, okuba = { name = "大きな奥歯", from = "がしゃどくろ", icon = 99 }, aotama = { name = "青い玉の骨", from = "がしゃどくろ", icon = 100 },
	-- 催しの討伐だけの品（items6）''')
r('"kanzashi", "hanagara", "kinba"','"kanzashi", "hanagara", "kubinuno", "kurotsume", "tegata", "san", "nawa", "hashira", "yarecho", "kukuri", "okuba", "aotama", "kinba"')
r('	shishi = { kinba = 2,','''	nunobito = { kubinuno = 1, kurotsume = 1 }, teshoji = { tegata = 1, san = 2, tama = 1 }, yanushi = { hashira = 2, yarecho = 1, nawa = 2, tama = 3 }, gashadokuro = { kukuri = 3, okuba = 1, aotama = 1, tama = 10 },
	shishi = { kinba = 2,''')
r('''tama = 6 } },
} :: { [string]: any }
F.charmOrder''','''tama = 6 } },
	kodoro = { name = "小さな灯籠", icon = 101, trait = "持てる水が一つ増え、戻る体力も一割五分増える", cost = { yarecho = 2, hashira = 2 } },
	mukifuda = { name = "字の無い木札", icon = 102, trait = "攻めと、体勢を崩す力が、六分ずつ上がる", cost = { san = 6, nawa = 3, tama = 5 } },
	menpu = { name = "白い面布", icon = 103, trait = "避けた時の気が八割増え、足も五分速くなる", cost = { kubinuno = 6, kurotsume = 3 } },
	akasuzu = { name = "赤紐の鈴", icon = 104, trait = "見切れる間が少し延び、見切った時の気が三割増える", cost = { tegata = 5, okuba = 1, tama = 6 } },
	kojizo = { name = "小さな地蔵", icon = 105, trait = "体力の上限が十五増え、受ける傷が八分減る", cost = { kukuri = 3, aotama = 1, tama = 7 } },
} :: { [string]: any }
F.charmOrder''')
r('"tsubaki", "kushi" }','"tsubaki", "kushi", "kodoro", "mukifuda", "menpu", "akasuzu", "kojizo" }'); r('"items5", "items6" }','"items5", "items6", "items7" }')
for a,b in [('(c == "kozuchi" and 1.08 or 1)','(c == "kozuchi" and 1.08 or c == "mukifuda" and 1.06 or 1)'),('(c == "tsurigane" and 1.12 or 1)','(c == "tsurigane" and 1.12 or c == "mukifuda" and 1.06 or 1)'),
 ('c == "byowa" and 25 or 0','c == "byowa" and 25 or c == "kojizo" and 15 or 0'),('c == "migawari" and 0.88 or 1','c == "migawari" and 0.88 or c == "kojizo" and 0.92 or 1'),('c == "kakewan" and 1.3 or 1','c == "kakewan" and 1.3 or c == "kodoro" and 1.15 or 1'),
 ('c == "kodaiko" and 1.5 or 1','c == "kodaiko" and 1.5 or c == "akasuzu" and 1.3 or 1'),('c == "hanekazari" and 2 or 1','c == "hanekazari" and 2 or c == "menpu" and 1.8 or 1'),('c == "hisago" and 1 or 0','(c == "hisago" or c == "kodoro") and 1 or 0'),('c == "mizusuzu" and 0.06 or 0','c == "mizusuzu" and 0.06 or c == "akasuzu" and 0.04 or 0'),('c == "yukibana" and 1.08 or 1','c == "yukibana" and 1.08 or c == "menpu" and 1.05 or 1')]: r(a,b)
r.save()
r=F('rbx/src/client/Way.luau'); r('''name = "tea", last = "call" },
}''','''name = "tea", last = "call" },
	{ start = { 0, -220 }, sato = "smith", ura = { 0, -197 }, door = "door", zen = "zen", rise = { 0, -120 }, zenOut = "zenOut", rooms = { 0, -62 }, rouka = { 0, 21 }, nushi = { 0, 27 }, kane = "bell2", hole = "hole", name = "dochou", last = { 0, 98.6 } },
}'''); r.save()
r=F('tools/rbx_items2.py'); r("raid('ui_items_raid', 'items6')\n","v.append(sheet('ui_items6', 'items7', False)); raid('ui_items_raid', 'items6')\n"); r.save()
r=F('rbx/src/client/Sounds.luau')
r('	v_chochin = {','''	roar_yanushi = { { { "roar_yanushi" }, 1.3, 0.97, 1.03 } }, roar_gashadokuro = { { { "roar_gashadokuro" }, 1.35, 0.98, 1.02 } },
	bones = { { { "bones" }, 0.9, 0.9, 1.1 } }, -- 骨が触れ合う
	v_nunobito = { { cloth, 0.9, 0.5, 0.62 }, { { 9125475148, 9125475139 }, 0.35, 0.5, 0.6 } },
	v_teshoji = { { { "creak" }, 0.7, 0.9, 1.15 }, { { 9113836687, 9113836859, 9113837029 }, 0.55, 0.6, 0.75 } },
	v_yanushi = { { { "creak" }, 1.0, 0.45, 0.55 }, { { 9113971531, 9125470306 }, 0.6, 0.4, 0.48 } },
	v_gashadokuro = { { { "bones" }, 1.1, 0.6, 0.72 }, { { 9113971531, 9125470306 }, 0.6, 0.36, 0.42 } },
	v_chochin = {'''); r.save()
r=F('tools/rbx_sound.py')
r("'roar_oboro', 'roar_honeonna', 'pc'}: sys.exit()","'roar_oboro', 'roar_honeonna', 'pc', 'ch6'}: sys.exit()")
open(R+'tools/rbx_sound.py','w').write(r.t[0]+'''# 六章：骨の触れ合う音、家主（梁の軋みと、床下から響く男の声）、がしゃどくろ（大勢の、名を呼ぶ息が、一つの喉に集まる）
if not sys.argv[1:] or 'ch6' in sys.argv[1:]:
    sys.argv += ['bones', 'roar_yanushi', 'roar_gashadokuro'] if sys.argv[1:] else []
    rg = np.random.default_rng(600)
    def tok(f, v): s = .16; t = t_(s); return v*(sum(a*np.sin(2*np.pi*f*q*t+q)*np.exp(-t*d) for q, a, d in ((1, 1, 46), (1.83, .7, 62), (2.71, .45, 90), (4.2, .25, 130)))+.5*bp(noise(s), 900, 4200)*np.exp(-t*190))
    def rattle(s, n, lo, hi, k=1.): return mix(s, *[(float(np.clip(rg.normal(s*.42, s*.2), .01, s-.2)), tok(rg.uniform(lo, hi), rg.uniform(.15, 1)**1.6*k)) for _ in range(n)])
    save('bones', room(rattle(1.3, 26, 330, 1250), 1.0, .24, 4200), .85)
    s = 3.4; t = t_(s); f = pt(t, (0, 34), (.9, 40), (1.3, 62), (2.2, 58), (3.4, 30)); e = pt(t, (0, 0), (.6, .25), (1.15, 1), (2.3, .9), (3.0, .3), (3.4, 0)); v, q = voice(f, ((180, 1.7), (430, 2.0), (900, 1.5), (1900, .7)), .5, 1., .06, 71)
    gr = np.clip(np.sin(2*np.pi*np.cumsum(pt(t, (0, 6), (1.0, 19), (1.7, 31), (3.4, 5)))/SR), 0, 1)**10; ck = sum(a*bp(gr*noise(s), c*.94, c*1.06) for c, a in ((230, 1.5), (520, 1.2), (1050, .8)))
    save('roar_yanushi', room(mix(4.2, (0, .8*np.tanh(2.2*nm(v*e))+.8*nm(ck*(.35+e))+.6*nm(lp(q, 95)*e)), (1.05, 1.1*taiko(1.2, 40)), (1.05, .5*rattle(1.2, 14, 160, 420))), 2.4, .42, 1700), .92)
    s = 4.4; t = t_(s); e = pt(t, (0, 0), (.5, .3), (1.2, 1), (2.6, .95), (3.5, .35), (4.4, 0)); x = np.zeros(len(t))
    for i in range(9): # 一人ずつ、少しずれて、息を合わせる
        d = rg.uniform(0, .5); a = rg.choice([1, 1.335, 1.5, .75]); fi = pt(t, (0, 96*a), (.7+d, 128*a), (1.3+d*.4, 165*a), (2.6, 156*a), (4.4, 74*a))*(1+.012*np.sin(2*np.pi*rg.uniform(3, 6)*t+i)); w, _ = voice(fi, ((rg.uniform(420, 620), 1.4), (rg.uniform(900, 1300), 1.1), (2600, .5)), .55, .5, .03, 80+i); x += nm(w)*rg.uniform(.5, 1)*np.clip((t-d)/.5, 0, 1)
    v, q = voice(pt(t, (0, 30), (1.2, 52), (2.6, 48), (4.4, 27)), ((130, 1.8), (330, 1.8), (760, 1.3)), .6, 1., .07, 95)
    save('roar_gashadokuro', room(mix(5.2, (0, .62*nm(x*e)+.85*np.tanh(2.3*nm(v*e))+.55*nm(lp(q, 80)*e)+.25*nm(bp(noise(s), 200, 1500)*e**1.5)), (0, .75*rattle(4.0, 80, 180, 900)), (1.15, 1.2*taiko(1.3, 38))), 3.8, .55, 2300), .93)
''')

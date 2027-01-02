import os; exec(open(os.environ['S']+'/e70.py').read())
D='rbx/src/shared/'
def ins(path,old,new,last=False):
    s=open(path).read(); i=s.rindex(old) if last else s.index(old); open(path,'w').write(s[:i]+new+s[i:])
ins(D+'Voice.luau','} :: { [string]: { any } }','''	-- 五章
	shino1 = { "「……お茶を。わたしに、くださるのですか。」", 5.5, 1 },
	shino2 = { "「みなさん、わたしのことを、話さないんです。……目も、合わせない。」", 8.2, 1 },
	shino3 = { "「雪がやんだら、迎えが来るんです。だから、まだ、ここに。」", 7.9, 1 },
	shino5 = { "「……うそ。みんな、そう言わなかった。」", 5.7, 1.1 },
	shino6 = { "「あなたも、言わないのね。」", 4.6, 1.1 },
	shino7 = { "「聞こえるでしょう。わたしは、ここに、いるの。」", 6.8, 1.3 },
	shino8 = { "「教えて。……あの人は、もう、来ないのね。」", 6.7, 1.3 },
	shino9 = { "「もう……撥が、持てない。」", 5.2, 1.2 },
	shino10 = { "「……そう。終わって、いたのね。」", 4.8, 1 },
	shino11 = { "「ええ。……もう、帰ります。」", 4.6, 1 },
	shino12 = { "「今年の雪は、長いのね。」", 4.5, 1 },
	shino13 = { "「宗兵衛さん、道が悪いから、遅れているのね。」", 6.2, 1 },
	shino14 = { "「……どうして、みんな、泣いているの。」", 5.1, 1 },
	nanashi16 = { "「志乃。長いこと、よく、待った。」", 5.0, 1 },
	nanashi17 = { "「迎えは、来ない。もう、待たなくていい。」", 5.3, 1 },
	nanashi18 = { "「……いい音だ。」", 2.1, 1 },
	nanashi19 = { "「……前？」", 1.9, 1 },
	banto1 = { "「お帰りなさいまし。」", 2.1, 1.1 },
	banto2 = { "「前は、お連れ様と、ご一緒で。」", 3.9, 1.1 },
''')
ins(D+'Story.luau','} :: { any }','''	{
		clues = {
			{ "fall", "落ちた提灯", "縄は、奥の揚屋へ伸びていた。" },
			{ "rope", "戻した灯", "灯が戻ると、三味線が鳴った。" },
			{ "sham", "弦に挟んだ紙", "「志乃には　言わぬこと」。" },
			{ "kage", "四つの影", "客は五人。一人だけ、影が無い。" },
			{ "tea", "五つ目の茶", "「みなさん、わたしのことを、話さないんです」。" },
			{ "yuki", "雪の鏡", "あの人だけが、まだ、冬にいる。" },
		},
		note = {
			{ ask = "誰だったか", ok = 4, list = { "揚屋の女将", "鏡を磨く男", "迎えに来るはずの客", "三味線弾きの、志乃" } },
			{ ask = "誰が隠していたか", ok = 1, list = { "黙っていた、街の皆", "灯を盗んだ者", "揚屋の番頭ひとり", "志乃自身" } },
			{ ask = "何を願っていたか", ok = 3, list = { "街の灯を、すべて消すこと", "国いちばんの弾き手になること", "待たなくてよいと、告げられること", "雪を、降らせ続けること" } },
		},
	},
''',True)
s=open(D+'Letters.luau').read(); s=s.replace('"wish" }','"wish", "fuda", "fumi" }'); open(D+'Letters.luau','w').write(s)
ins(D+'Letters.luau','} :: { [string]: any }','''	fuda = { ch = 5, name = "弦に挟んだ紙", at = "灯籠の花街　揚屋の大広間", a = "志乃には　言わぬこと\\n皆　承知のこと", b = "三味線の弦の下に、小さく折って、挟んであった。\\n何を言わないのかは、書かれていない。\\n下に、いくつもの名。街の者の、ほとんどだ。\\n……折り目は、一度も、開かれていない。" },
	fumi = { ch = 5, name = "縁側の文", at = "灯籠の花街　雪の中庭", a = "雪が　やむころに\\n迎えに行く\\n宗兵衛", b = "何度も開いて、畳んだ跡がある。\\n差出人の名のところだけ、字が、薄れて消えかけている。\\n霧に名をとられた者の文は、こうなる。\\n……この男は、もう、誰も迎えに来ない。" },
''')
s=open(D+'Yokai.luau').read(); s=s.replace('"jorogumo", "shishi" }','"jorogumo", "chochin", "shamisen", "oboro", "honeonna", "shishi" }'); open(D+'Yokai.luau','w').write(s)
ins(D+'Yokai.luau','} :: { [string]: any }\nreturn Y','''	chochin = { name = "提灯お化け", yomi = "ちょうちんおばけ", line = "軒に戻れなくなった、灯り", text = "花街の、軒から落ちた提灯。\\n灯の無い夜がこわくて、人の灯を、喰いに来る。", hint = "口の奥が明るくなったら、火を吐く。横へ回って斬る。",
		shots = {
			{ clip = "idle", sec = 1.9, from = { 0.9, 0.5, 2.0 }, to = { 0.6, 0.6, 1.7 }, sound = "rustle", fov = 42 },
			{ clip = "fly", sec = 1.5, from = { -1.8, 0.5, 2.2 }, to = { -1.3, 0.6, 2.0 }, go = 0.7, sound = "rustle", fov = 48 },
			{ clip = "spit", sec = 3.6, stop = 1.15, go = 0.7, was = 0.7, from = { 0.5, 0.6, 3.0 }, to = { 0.4, 0.65, 2.7 }, voice = true, fov = 48, turn = 14, name = true },
		} },
	shamisen = { name = "三味長老", yomi = "しゃみちょうろう", line = "弾き手を失くした、古い三味線", text = "長く弾かれた三味線が、年をとったもの。\\n終わりの曲を、もう一度だけ、聴かせたがる。", hint = "撥を高く上げたら、まわりに音の輪が広がる。離れるか、見切る。",
		shots = {
			{ clip = "idle", sec = 2.0, from = { 0.8, 0.8, 1.8 }, to = { 0.55, 0.85, 1.5 }, sound = "sham1", fov = 42 },
			{ clip = "run", sec = 1.4, from = { -1.8, 0.4, 2.2 }, to = { -1.3, 0.5, 2.0 }, go = 0.8, sound = "creak", fov = 50 },
			{ clip = "chord", sec = 3.6, stop = 0.92, go = 0.8, was = 0.8, from = { 0.35, 0.7, 3.0 }, to = { 0.28, 0.75, 2.7 }, voice = true, fov = 48, turn = 14, name = true },
		} },
	oboro = { name = "朧車", yomi = "おぼろぐるま", line = "迎えの客を、乗せそびれた牛車", text = "花街へ、客を迎えに来た車。\\n待つうちに火がつき、いまも、乗る者を探している。", hint = "車輪に火が付いたら、まっすぐ突っ込んでくる。横へ避けて、止まった所を斬る。",
		shots = {
			{ clip = "idle", sec = 2.1, from = { 0.8, 0.3, 1.9 }, to = { 0.6, 0.35, 1.6 }, sound = "creak", vol = 0.8, fov = 44 },
			{ clip = "walk", sec = 1.9, from = { -1.8, 0.3, 2.4 }, to = { -1.4, 0.35, 2.1 }, go = 0.8, sound = "oni_step", fov = 48 },
			{ clip = "roar", sec = 4.0, stop = 1.2, go = 0.8, was = 0.8, from = { 0.5, 0.35, 3.3 }, to = { 0.4, 0.4, 3.0 }, voice = true, fov = 54, turn = 14, name = true },
		} },
	honeonna = { name = "骨女", yomi = "ほねおんな", line = "雪の中で、弾き続ける女", text = "迎えの来ない冬を、一人で弾き続けた。\\n打掛の下は、もう、骨だけになっている。", hint = "姿を消したら、雪に付く足あとと、三味線の音を追う。打掛が裂けた時が、斬り時。",
		shots = {
			{ clip = "idle", sec = 2.3, from = { 0.8, 0.7, 1.9 }, to = { 0.55, 0.8, 1.5 }, look = "Head", sound = "sham2", vol = 0.8, fov = 42 },
			{ clip = "walk", sec = 2.0, from = { -1.8, 0.25, 2.6 }, to = { -1.4, 0.3, 2.3 }, go = 0.9, sound = "step_snow", fov = 50 },
			{ clip = "roar", sec = 4.4, stop = 1.3, go = 0.9, was = 0.9, from = { 0.5, 0.4, 3.8 }, to = { 0.38, 0.45, 3.4 }, voice = true, fov = 54, turn = 14, name = true },
		} },
''')
ed(D+'Forge.luau',('	-- 催しの討伐だけの品（items6）\n','''	aka = { name = "短冊の赤紙", from = "提灯お化け", icon = 61 }, takeb = { name = "提灯の竹骨", from = "提灯お化け", icon = 62 }, hizara = { name = "煤けた火皿", from = "提灯お化け", icon = 63 }, gen = { name = "三味線の弦", from = "三味長老", icon = 64 }, bachi = { name = "欠けた撥", from = "三味長老", icon = 65 },
	nagae = { name = "金具の漆木", from = "朧車", icon = 66 }, ya = { name = "焦げた輻", from = "朧車", icon = 67 }, sudare = { name = "簾の切れ", from = "朧車", icon = 68 }, kanzashi = { name = "銀の簪", from = "骨女", icon = 69 }, hanagara = { name = "椿柄の布", from = "骨女", icon = 70 },
	-- 催しの討伐だけの品（items6）
'''),('"kinuito", "ashi", "kinba"','"kinuito", "ashi", "aka", "takeb", "hizara", "gen", "bachi", "nagae", "ya", "sudare", "kanzashi", "hanagara", "kinba"'),
('	shishi = { kinba = 2,','	chochin = { aka = 1, takeb = 1, hizara = 1 }, shamisen = { gen = 2, bachi = 1, tama = 1 }, oboro = { nagae = 2, ya = 2, sudare = 1, tama = 3 }, honeonna = { kanzashi = 1, hanagara = 3, tama = 9 },\n	shishi = { kinba = 2,'),
('} :: { [string]: any }\nF.charmOrder','''	kochochin = { name = "小提灯の根付", icon = 71, trait = "水を飲む間も、体力の戻りが五割速くなる", cost = { aka = 4, takeb = 3 } },
	tekagami = { name = "手鏡", icon = 72, trait = "奥義のあと、気が一割五分のこる", cost = { hizara = 3, sudare = 2, tama = 4 } },
	yukibana = { name = "雪の結晶", icon = 73, trait = "避けられる間が、少し長くなる", cost = { gen = 5, hanagara = 2 } },
	tsubaki = { name = "椿の飾り", icon = 74, trait = "見切ったあと、五秒のあいだ攻めが二割上がる", cost = { hanagara = 4, bachi = 3, tama = 5 } },
	kushi = { name = "蒔絵の櫛", icon = 75, trait = "無双のあいだ、受ける傷が半分になる", cost = { kanzashi = 2, nagae = 4, tama = 6 } },
} :: { [string]: any }
F.charmOrder'''),('"hasami", "kumihimo" }','"hasami", "kumihimo", "kochochin", "tekagami", "yukibana", "tsubaki", "kushi" }'))
s=open(D+'Tale.luau').read(); i=s.index('} :: { any }\n-- 人物'); s=s[:i]+'''	{ no = "五", name = "知らぬが花", need = 5, film = { 5, 15, 5 }, left = "大門で、番頭が頭を下げる。「お帰りなさいまし」\\n「前は、お連れ様と、ご一緒で」", pages = {
		{ v = "e1", t = "霧のない街", s = "霧のない街だった。灯りはどこまでも続き、誰の姿も、見えない。\\n落ちた提灯を一つ、元の軒へ戻すと、三味線が、鳴り始めた。" },
		{ v = "e2", t = "五つ目の茶", s = "客は四人と、声が言う。障子の影も、四つ。けれど座布団は、五つ。\\n影のない席へ茶を出すと、志乃という女が、初めて、口を開いた。" },
		{ v = "e3", t = "来ない迎え", s = "約束した人は、霧の中で名を失い、もう、志乃を覚えていない。\\n街の者は、みな知っていて、本人にだけ、言わなかった。" },
		{ v = "e4", t = "雪の椿", s = "骨になっても、志乃は、弾き続けていた。終わったのだと、知るために。\\n「前は、お連れ様と、ご一緒で」\\n番頭の言う連れを、名無しは、覚えていない。" },
	} },
'''+s[i:]
s=s.replace('	{ name = "面の剣士"','	{ name = "志乃", img = "mem_shino", role = "骨女", of = { { 5, "花街の、三味線弾き。迎えに来る人を、雪の中で待っていた。\\n待たなくてよいと、誰も、教えてやらなかった。" } } },\n	{ name = "番頭", img = "mem_banto", role = "花街の揚屋の番頭", of = { { 5, "大門で、名無しに「お帰りなさいまし」と言った。\\n前にも、来たことがあるらしい。連れと、二人で。" } } },\n	{ name = "面の剣士"'); open(D+'Tale.luau','w').write(s)
ed('rbx/src/server/World.luau',('"jorogumo", "shishi" }','"jorogumo", "chochin", "shamisen", "oboro", "honeonna", "shishi" }'),
('					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false\n					p.CastShadow = n ~=','					if mesh[n][1] == "glowr" then p.Material, p.Color = Enum.Material.Neon, Color3.fromRGB(255, 84, 40) end -- 花街の、赤い提灯\n					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false\n					p.CastShadow = mesh[n][1] ~= "glowr" and n ~='),
('"HiTorii", "HiIto" }','"HiTorii", "HiIto", "OchiPlank", "OchiShoji" }'))
ed('rbx/src/client/Props.luau',('Color3.fromRGB(150, 184, 200) or Color3','Color3.fromRGB(150, 184, 200) or l[6] == 2 and Color3.fromRGB(255, 96, 54) or Color3'))
ed('rbx/src/client/Way.luau',(' last = "ladder" },\n}',' last = "ladder" },\n	{ start = { 0, -184 }, street = { 0, -174 }, lamp = "fall", shami = { 0, -146 }, door = "door", hall = { 0, -74 }, oboro = { 0, -60 }, inn = "sham", guest = "kettle", mirror = "roomOut", snow = "oka", name = "tea", last = "call" },\n}'))

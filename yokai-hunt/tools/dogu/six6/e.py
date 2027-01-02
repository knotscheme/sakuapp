exec(open('/tmp/claude-0/s/610201669388/scratchpad/six6/a.py').read().split("r=F('rbx/src/shared/Stage.luau')")[0])
r=F('rbx/src/client/After.luau')
r('''-- 始まり：石が砕け、''','''-- 六章の終わり：朝の里。団子と、落ちない墨。綴が、知っていたと認める
S[6] = { sec = 37, base = 0, cam = function(t: number)
	local p, l
	if t < 7.6 then p, l = view(0, { 1.2, -217.4, 2.0 }, { 6.0, -210.4, 1.35 }, { 1.9, -215.8, 1.75 }, t / 7.6); return p, l, 50 end
	if t < 14.4 then p, l = view(0, { 3.75, -212.15, 1.66 }, { 5.3, -210.45, 1.36 }, { 3.95, -212.0, 1.6 }, (t - 7.6) / 6.8); return p, l, 38 end
	if t < 22.6 then p, l = view(0, { -1.55, -209.6, 1.62 }, { -2.0, -206.3, 1.5 }, { -1.65, -208.9, 1.6 }, (t - 14.4) / 8.2); return p, l, 38 end
	if t < 30 then p, l = view(0, { -2.65, -204.75, 1.66 }, { -0.4, -209.1, 1.45 }, { -2.55, -205.1, 1.64 }, (t - 22.6) / 7.4); return p, l, 40 end
	p, l = view(0, { 0.6, -213.6, 1.5 }, { -1.6, -206.6, 1.5 }, { 1.4, -217.0, 2.1 }, (t - 30) / 7)
	return p, l, 46
end, open = function(c: any)
	-- 夜の姿を、朝へ戻す。布の垂れた通りも、名の無い家も、もう無い
	local L = game:GetService("Lighting")
	local air = L:FindFirstChildOfClass("Atmosphere") :: any
	L.ClockTime, L.Brightness, L.Ambient, L.OutdoorAmbient = 6.7, 2.4, Color3.fromRGB(112, 106, 102), Color3.fromRGB(176, 166, 156)
	if air then air.Color, air.Decay, air.Density = Color3.fromRGB(214, 200, 182), Color3.fromRGB(196, 160, 126), 0.30 end
	local set = workspace:FindFirstChild("Scene") or workspace:FindFirstChild("Map")
	for _, o in set and set:GetChildren() or {} do
		if o:IsA("BasePart") and o.Position.Z < -165 * M then
			local n = string.sub(o.Name, 1, 4)
			if n == "Tare" or string.sub(n, 1, 3) == "Ie6" then o.Transparency = 1 end
			if string.find(o.Name, "Glow") then o.Material, o.Color = Enum.Material.SmoothPlastic, Color3.fromRGB(206, 188, 156) end
		end
	end
	c.at(0.1, function()
		c.cast("hatsu", 5.4, -210.3, 3.2, -211.9); c.cast("hero", 3.2, -211.9, 5.4, -210.3)
		local a = c.folk.hero; if a then a.p:play("idle", { fade = 0 }) end
	end)
	for i = 0, 3 do c.at(0.4 + i * 1.7, function() Fx.sound("furin", nil, 0.10, 1.2 + i * 0.1) end) end
	c.at(1.0, function() c.text("目が覚めると、朝だった。里には、声が、戻っていた。", 3.4) end)
	c.at(4.6, function() c.pose("hatsu", "talk"); c.say("hatsu1") end)
	c.at(8.2, function() c.pose("hatsu", "talk"); c.say("hatsu2") end)
	c.at(11.4, function() Fx.sound("suzu", nil, 0.35, 0.9); c.text("手の墨は、落ちない。懐に、鈴の付いた、赤い組紐がある。", 3.0) end)
	c.at(14.3, function() c.leave("hatsu"); c.leave("hero") end)
	c.at(14.5, function() c.cast("tsuzuri", -2.0, -206.3, -0.4, -209.1); c.cast("hero", -0.4, -209.1, -2.0, -206.3) end)
	c.at(15.2, function() c.pose("tsuzuri", "talk"); c.say("tsuzuri1") end)
	c.at(19.0, function() c.say("tsuzuri2") end)
	c.at(23.0, function() c.say("tsuzuri3") end)
	c.at(26.8, function() c.say("nanashi24") end)
	c.at(30.4, function() c.pose("tsuzuri", "idle"); c.text("綴は、帳面を閉じた。……その帳面の字が、半分、自分の字に見えた。", 5.4) end)
end }
-- 始まり：石が砕け、'''); r.save()
r=F('rbx/src/client/Quest6.luau')
r('function Q.reset() st.raged','function Q.reset() turned = -1; st.raged'); r.save()
r=F('rbx/src/client/Village.luau')
r('CLOTH[far() < 2 and 0 or math.min(far(), 5)]','CLOTH[far() < 2 and 0 or math.min(far(), 6)]')
r('''	}
	-- 着物屋の女主人。''','''		{ -- 六章の後：手の墨が、落ちない。里の下の話には、誰も、触れない
			tomori = { { "燈「……おかえり。よく、眠れなかったのね」", "燈「その墨。……洗っても、落ちないでしょう」", "燈は、なぜ知っているのかを、言わなかった。" }, { "燈「里の下に、何かあったの？」", "燈「……いいえ。聞いただけ。忘れて」" } },
			rokurota = { { "六郎太「炉の火を落とした覚えが、無い。だが、朝には冷えていた」", "六郎太「……誰か、来たか」" }, { "六郎太「その骨は、打たん。……いや。打って、残すべきか」", "六郎太「名が無いなら、刀の名に、してやれ」" } },
			ibuki = { { "伊吹「昨夜、おまえ、どこにいた。門は、一度も開いてないぞ」", "伊吹「……夢？　夢で、手は汚れないだろ」" }, { "伊吹「その鈴、いい音だな。どこで買った」", "伊吹「前にも、聞いた気がする。……誰かの、腰で」" } },
			tsuzuri = { { "綴「軽蔑しますか。それでも、図鑑には、妖怪、と書きます」", "綴「人、と書いた頁は、破いてあります。……全部、取ってありますけど」" }, { "綴「名の無い人たちの頁を、一枚、空けました」", "綴「何も書きません。空けておく、というのが、記録です」" }, { "綴「わたしの帳面の、半分は、誰の字なのか」", "綴「……その話は、まだ、できません」" } },
			chiyo = { { "千代「墨は、皮の下まで入っている。……変ね。痛くないの？」", "千代「薬では、落ちないわ。たぶん、落とすものじゃ、ないのよ」" }, { "千代「床の下から、音がする、と言う人が増えたの」", "千代「みんな、眠り薬を欲しがるだけ。……誰も、床を、はがさない」" } },
			kotaro = { { "小太郎「畳の下って、なにがあるの？」", "小太郎「じいちゃんに聞いたら、こわい顔で、なにも無い、って」" }, { "小太郎「おれ、名前、ちゃんと書けるようになったんだ」", "小太郎「あちこちに書いとく。忘れられても、読めるように」" } },
			gensai = { { "玄斎「……見たのか」", "玄斎は、それきり、何も言わなかった。" }, { "玄斎「数を書かぬのは、慈悲じゃ。名を問わぬのも、慈悲じゃ」", "玄斎「……そう、教わった」" } },
			zenimaru = { { "銭丸「旦那、手を洗いなせえ。縁起が悪いや」", "銭丸「……その墨、うちで売った物じゃ、ありませんぜ。古すぎる」" }, { "銭丸「北の浜に、忘れない村があるって噂でさ」", "銭丸「誰も、よそへ話したがらねえ。覚えてるってのも、難儀なもんで」" } },
			sumi = { { "澄「灯りが、一度、みな消えた。……誰も、気づいていない」", "澄「一つだけ、消えなかった。三十一個目だ」" }, { "澄「隣を照らす灯りは、自分の足もとを、照らさない」", "澄「持っている者が、いちばん、暗い所にいる」" } },
			shiro = { { "シロが、あなたの懐に、鼻を寄せた。", "鈴が鳴る。シロの首の鈴と、同じ音だった。" }, { "シロは、畳の部屋には、入ろうとしない。", "縁の下を、じっと、見ている。" } },
			hatsu = { { "ハツ「六本目の団子が、毎朝、無くなるんだよ」", "ハツ「気味が悪い？　いいや。……食べてくれるなら、焼くさ」" }, { "ハツ「あんたの手、まだ黒いねえ」", "ハツ「いいよ、そのままで。団子の味は、変わらないから」" } },
			itono = { { "糸乃「袖の裏まで、墨が。……これは、繕えません」", "糸乃「でも、柄にすることは、できます。四つ目の、柄に」" }, { "糸乃「名前の残っていない人の分は、どうやって織ればいいんでしょう」", "糸乃「……無地、ですね。きっと。いちばん、いい糸で」" } },
		},
	}
	-- 着物屋の女主人。''')
r('''"女主人「二人分、並べてね。……気のせいかね」" } },
''','''"女主人「二人分、並べてね。……気のせいかね」" } },
		[6] = { { "女主人「顔を布で巻いた人が、夢に出てきてね」", "女主人「あの布、うちの反物だったよ。……売った覚えは、無いのに」" }, { "女主人「あんたの面布、縫い目が、いい仕事だ」", "女主人「誰が縫ったんだろうね。……大事に、されていたんだよ」" } },
'''); r.save()
r=F('rbx/src/first/Loading.client.luau')
r('local sheet = new and Img.text3 or','local ura = scene == "ura" -- 六章は、四枚目\nlocal sheet = ura and Img.text4 or new and Img.text3 or')
r('sando = { 450, 4, 160, 470 } }','sando = { 450, 4, 160, 470 }, ura = { 40, 4, 180, 470 } }')
r('or scene == "hana" then table.insert(inks, cut(scene == "stair" and 576','or scene == "hana" or ura then table.insert(inks, cut((scene == "stair" or ura) and 576')
r('or (more or new) and 4 or 8)','or (more or new or ura) and 4 or 8)'); r.save()
r=F('tools/rbx_load.py')
i=r.t[0].index("def third"); 
r("Image.fromarray(np.dstack([rgb, a*255]).clip(0, 255).astype(np.uint8)).save(f'{O}/load_text3.png')\n","Image.fromarray(np.dstack([rgb, a*255]).clip(0, 255).astype(np.uint8)).save(f'{O}/load_text3.png')\n    #@@\n")
r.save()

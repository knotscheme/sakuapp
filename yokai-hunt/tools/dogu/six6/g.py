exec(open('/tmp/claude-0/s/610201669388/scratchpad/six6/a.py').read().split("r=F('rbx/src/shared/Stage.luau')")[0])
r=F('rbx/src/shared/Ruby.luau')
ws="覚める=さ 覚めると=さ 染み=し 染みて=し 茶屋=ちゃや 鍛冶屋=かじや 槌=つち 台=だい 串=くし 半鐘=はんしょう 七つ=なな 七つ目=ななつめ 七人目=しちにんめ 土に埋もれた帳=つち,う,ちょう 帳=ちょう 帳だけ=ちょう 帳を=ちょう 建って=た 入口=いりぐち 味=あじ 気味=きみ 見慣れ=みな 結び方=むす,かた 買った=か 軽蔑=けいべつ 頁=ページ 記録=きろく 痛く=いた 慈悲=じひ 問わ=と 売った=う 売る=う 浜=はま 忘れ浜=わす,はま 噂=うわさ 難儀=なんぎ 照ら=て 入ろう=はい 毎朝=まいあさ 無地=むじ 巻いた=ま 用意=ようい 早い=はや 死に=し 死んだ=し 掴ま=つか 桟=さん 潰れ=つぶ 耐え=た 荒縄=あらなわ 八割=はちわり 紐=ひも 赤紐=あかひも 延び=の 七章=しちしょう 第七章=だいしちしょう 旅の者=たび,もの 侍=さむらい 剣士=けんし 滅ぼ=ほろ 墓=はか 面布=めんぷ 灯籠=とうろう".split()
L=r.t[0].split('\n'); ln=L[10]; have=set(w.split('=')[0] for w in ln.replace('"',' ').split() if '=' in w)
add=[w for w in ws if w.split('=')[0] not in have]; print(len(add), ln[-6:]); i=ln.rindex('端=はし'); L[10]=ln[:i]+' '.join(add)+' '+ln[i:]; r.t[0]='\n'.join(L); r.save()
r=F('rbx/tests/sim.luau')
r('["5"] = "shiranuga", ["20"]','["5"] = "shiranuga", ["6"] = "uranosato", ["20"]'); r('"honeonna", "shino", "banto" } do','"honeonna", "nunobito", "teshoji", "yanushi", "gashadokuro", "shino", "banto" } do'); r('"honeonna", "shishi", "airobo" }','"honeonna", "nunobito", "teshoji", "yanushi", "gashadokuro", "shishi", "airobo" }')
r('''				State:SetAttribute("Clues", all); Ch.set(F)''','''				if CH == 6 then
					all = "ro,dango"; State:SetAttribute("Ura", true); State:SetAttribute("UraAt", T - 60)
					if F ~= "door" and F ~= "zen" then all ..= ",wan" end
					if F ~= "door" and F ~= "zen" and F ~= "zenOut" and F ~= "rooms" then all ..= ",same" end
					if F == "hole" or F == "name" or F == "last" then all ..= ",ana"; State:SetAttribute("Hole", true) end
					if F == "last" then all ..= ",dochou" end
				end
				State:SetAttribute("Clues", all); Ch.set(F)''')
r('''		h.MoveDirection = dir_
''','''		if CH == "uranosato" and process.env.STILL ~= "0" then -- 灯りが消えたら、動かない
			local dk, hs = State:GetAttribute("Dark") or 0, State:GetAttribute("Hush") or 0
			if dk > 0 and T - dk < 4.0 then log.darks = log.darks or {}; log.darks[dk] = true; dir_ = V.zero end
			if hs > T then nextAct = math.max(nextAct, T + 0.2); log.hush = log.hush or {}; log.hush[hs] = true; dir_ = V.zero end
		end
		h.MoveDirection = dir_
'''); r.save()
r=F('rbx/tests/bot.luau')
r('''		if s == "name" then
			local c =''','''		if s == "name" and Stage.n == 6 and not has("dochou") then return use("dochou") end
		if s == "name" then
			local c =''')
r('''				else X.name(Stage.n == 5''','''				elseif Stage.n == 6 then key("Q") -- 三つとも白いまま、閉じる
				else X.name(Stage.n == 5''')
r('''		if s == "start" then return { 0, -122 }''','''		if Stage.n == 6 then
			if get("Wave") ~= 0 then return nil end
			if s == "start" then return { 0, -219 }
			elseif s == "sato" then return use(not has("ro") and "smith" or not has("dango") and "tea" or "bell")
			elseif s == "door" or s == "zenOut" or s == "bell2" or s == "hole" then return use(s)
			elseif s == "kane" then return use("bell2")
			elseif s == "zen" then if Hud.choosing() and now() > at then tries.zen = (tries.zen or 0) + 1 end; return use("zen", (tries.zen or 0) > 1 and "Two" or "One") -- 一度は、飲む
			elseif s == "rooms" then
				local o, k = get("Odd"), get("Room")
				local good = o == "" and "fuL" or "fu" .. string.sub(o, 1, 1)
				if k == 2 and not tries.miss then local q = good == "fuL" and "fuR" or "fuL"; local p = use(q); if at > now() + 0.8 then tries.miss = true end; return p end
				return use(good)
			elseif s == "rouka" then return { 0, 22 }
			elseif s == "last" then return use("dochou") end
			return nil
		end
		if s == "start" then return { 0, -122 }'''); r.save()
r=F('tools/rbx_live.py')
r('"tengu", "ushioni", "jorogumo", "honeonna" }','"tengu", "ushioni", "jorogumo", "honeonna", "yanushi", "gashadokuro" }'); r('"shiranuga", [20]','"shiranuga", "uranosato", [20]'); r.save()

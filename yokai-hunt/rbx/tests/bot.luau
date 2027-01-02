-- 二章・三章を、道と物をよけて歩き、画面のボタンだけで最後まで進める動かし手（sim.luau から呼ぶ）
return function(X: any): any
	local Stage, Rules, C, State, player, Hud, Note, key, now = X.Stage, X.Rules, X.C, X.State, X.player, X.Hud, X.Note, X.key, X.now
	local workspace_ = X.server
	local M, G = 3.2, 0.4
	local DBG = X.debug
	local pt = Stage.data.pt
	local B: any = { far = {}, stuck = nil }
	local open: { [number]: boolean } = {}
	local function firm(x: number, y: number): boolean -- 四章の巣：葉の付いていない縦糸の上だけ
		if y > -84 or y < -125 then return true end
		local w = pt.web -- 遊びの側（Quest4 の firm）と同じ決まり。少し内側を歩く
		local c, k = false, 12
		for i = 1, 12 do
			local a, b = pt["spoke" .. i], pt["spoke" .. k]
			if (a[2] > y) ~= (b[2] > y) and x < (b[1] - a[1]) * (y - a[2]) / (b[2] - a[2]) + a[1] then c = not c end
			k = i
		end
		if not c or (x - w[1]) ^ 2 + (y - w[2]) ^ 2 < 1.5 ^ 2 then return true end
		for i = 1, 12 do
			local s = pt["spoke" .. i]
			if s[3] == 1 then
				local dx, dy = s[1] - w[1], s[2] - w[2]; local l = math.sqrt(dx * dx + dy * dy)
				local a = ((x - w[1]) * dx + (y - w[2]) * dy) / l
				if a > 0 and math.abs((x - w[1]) * dy - (y - w[2]) * dx) / l < 0.62 then return true end
				if a > l - 1.3 and (x - s[1]) ^ 2 + (y - s[2]) ^ 2 < 1.4 ^ 2 then return true end
			end
		end
		return false
	end
	local function id(i: number, j: number): number return (i + 500) * 2000 + j + 1000 end
	local function free(i: number, j: number): boolean
		local k = id(i, j)
		if open[k] ~= nil then return open[k] end
		local x, y = i * G, j * G
		local ok = Rules.edge(Stage.path, x, y) < -0.36 and (Stage.n ~= 4 or firm(x, y))
		if ok then
			local lo = Stage.h(y) + 0.7
			for _, b in Stage.data.solid do
				if b[9] ~= "Floor" and b[3] - b[8] / 2 < lo + 1.0 and b[3] + b[8] / 2 > lo then
					local q = math.rad(b[4]); local dx, dy = x - b[1], y - b[2]
					local u, v = dx * math.cos(q) + dy * math.sin(q), -dx * math.sin(q) + dy * math.cos(q)
					if math.abs(u) < b[6] / 2 + 0.28 and math.abs(v) < b[7] / 2 + 0.28 then ok = false; break end
				end
			end
		end
		open[k] = ok
		return ok
	end
	local field, fkey = {}, ""
	-- 目的地からの道のりを広げ、足元から近い方へ下る
	function B.way(x: number, y: number, gx: number, gy: number): (number, number)
		local step = State:GetAttribute("Step")
		if Stage.n == 24 and step == "start" and y > 200.5 then local dx, dy = gx - x, gy - y; local l = math.sqrt(dx * dx + dy * dy); return l > 0.05 and dx / l or 0, l > 0.05 and dy / l or 0 end -- 床板の上は、まっすぐ狙って歩く
		local k = string.format("%.0f,%.0f,%s", gx / G, gy / G, step)
		local ti, tj, td = 0, 0, 1e9
		if k ~= fkey then
			local a, b = math.round(gx / G), math.round(gy / G)
			for i = a - 7, a + 7 do for j = b - 7, b + 7 do if free(i, j) then local d = (i * G - gx) ^ 2 + (j * G - gy) ^ 2; if d < td then ti, tj, td = i, j, d end end end end
			fkey, field = k, {}
			if td > 1e8 then B.stuck = "行けない所 " .. gx .. " " .. gy; return 0, 0 end
			B.far[k] = math.sqrt(td)
			local list, n = { { ti, tj } }, 1
			field[id(ti, tj)] = 0
			local h = 1
			while h <= n do
				local c = list[h]; h += 1
				local d = field[id(c[1], c[2])]
				for _, o in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
					local i, j = c[1] + o[1], c[2] + o[2]
					if field[id(i, j)] == nil and free(i, j) and (o[1] == 0 or o[2] == 0 or free(c[1] + o[1], c[2]) and free(c[1], c[2] + o[2])) then
						field[id(i, j)] = d + 1; n += 1; list[n] = { i, j }
					end
				end
			end
		end
		local i, j = math.round(x / G), math.round(y / G)
		local best, bi, bj = 1e9, i, j
		for a = -2, 2 do for b = -2, 2 do local d = field[id(i + a, j + b)]; if d and (math.abs(a) < 2 and math.abs(b) < 2 or free(i + math.round(a / 2 + 0.01), j + math.round(b / 2 + 0.01)) and free(i + math.round(a / 2 - 0.01), j + math.round(b / 2 - 0.01))) then local s = d + 0.7 * math.sqrt((((i + a) * G - x) ^ 2 + ((j + b) * G - y) ^ 2)) / G; if s < best and (a ~= 0 or b ~= 0 or d == 0) then best, bi, bj = s, i + a, j + b end end end end
		if best > 1e8 and (step == "boss" or (State:GetAttribute("Wave") or 0) ~= 0) then local dx, dy = gx - x, gy - y; local l = math.sqrt(dx * dx + dy * dy); return l > 0.05 and dx / l or 0, l > 0.05 and dy / l or 0 end -- 壁ぎわへ押された時は、まっすぐ戻る
		if now() - (B.asked or -9) > 0.5 then B.lost = nil end -- しばらく道を聞いていなければ、前に迷った時刻は忘れる
		B.asked = now()
		if best <= 1e8 then B.lost = nil else B.lost = B.lost or now() end
		if best > 1e8 and now() - B.lost < 2 then return 0, 0 end -- 場面が移る間は、待つ
		if best > 1e8 then B.stuck = string.format("道が無い %.1f %.1f → %.1f %.1f (%s)", x, y, gx, gy, step); return 0, 0 end
		local dx, dy = bi * G - x, bj * G - y
		local l = math.sqrt(dx * dx + dy * dy)
		if l < 0.12 then return 0, 0 end
		return dx / l, dy / l
	end
	local at, memo, named, tries = 0, 0, 0, {}
	local function use(name: string, choice: string?): any
		local q = pt[name]
		B.want = name
		if not q then error("点が無い " .. name) end
		if B.near then
			if DBG and now() % 1 < 0.02 then print("BOT", name, B.x, B.y, now(), at, Hud.choosing(), Hud.reading()) end
			local d = math.sqrt((B.x - q[1]) ^ 2 + (B.y - q[2]) ^ 2)
			if d < 2.0 and now() > at then
				at = now() + 0.9
				if Hud.choosing() then key(choice or "One") else key("Q") end
			end
		end
		return q
	end
	local has = function(k: string): boolean return table.find(string.split(State:GetAttribute("Clues") or "", ","), k) ~= nil end
	local get = function(k: string): any return State:GetAttribute(k) end
	if Stage.n == 21 then
		for k, q in { b_geta = { -3.9, -148.9 }, b_to = { 4.1, -122.2 }, b_modoru = { 1.1, -94.9 }, b_hami = { 0.95, -87.4 }, b_seki1 = { -1.70, -118.85 }, b_seki2 = { -3.6, -122.1 }, b_shitsu = { 0, -62.6 }, b_kao = { pt.kao[1], pt.kao[2] - 1 }, b_kane = { pt.kane[1], pt.kane[2] - 0.9 }, b_hokora = { pt.hokora[1] + 0.4, pt.hokora[2] }, b_taore = { pt.taore[1], pt.taore[2] - 1 } } do pt[k] = q end
	end
	if Stage.n == 24 then
		for k, q in { b_fumen = { 0, pt.fumen1[2] - 1.3 }, b_ban = { pt.ban[1] + 1.3, pt.ban[2] }, b_hako1 = { pt.hako1[1], pt.hako1[2] - 1.2 }, b_hako2 = { pt.hako2[1], pt.hako2[2] - 1.2 }, b_hako3 = { pt.hako3[1], pt.hako3[2] - 1.2 }, b_gaku = { pt.piano[1] - 1.0, pt.piano[2] - 1.1 }, b_piano = { pt.piano[1], pt.piano[2] - 1.1 }, b_kami = { pt.dan[1], pt.dan[2] - 1 }, b_sho = { pt.sho[1] - 0.3, pt.sho[2] - 0.4 } } do pt[k] = q end
	end
	function B.kagi(x: number, y: number): any -- 夜鳴き：唄の止まっている間は、床の鍵を順に踏みに行く。一度は、間違える
		local K = X.Kyoku
		if (State:GetAttribute("UtaTo") or 0) > workspace_() then return nil end
		local k = K.JUN[(State:GetAttribute("Uta") or 0) + 1]
		if not k then return nil end
		if not tries.kagi and State:GetAttribute("Uta") == 1 then k = 2; local p = pt.kagi2; if (x - p[1]) ^ 2 + (y - p[2]) ^ 2 < 0.5 then tries.kagi = true end end
		return pt["kagi" .. k]
	end
	if Stage.n == 23 then
		for k, q in { b_toban = { 1.1, pt.toban[2] }, b_hari = { pt.hari[1], pt.hari[2] + 1.2 }, b_kaga1 = { pt.kaga1[1], pt.kaga1[2] - 1.1 }, b_kaga2 = { pt.kaga2[1], pt.kaga2[2] - 1.1 }, b_kaga3 = { pt.kaga3[1], pt.kaga3[2] - 1.1 }, b_ban = { pt.ban[1] + 0.4, pt.ban[2] - 0.3 }, b_to = { pt.to[1], pt.to[2] - 1.1 }, b_ita = { pt.dan[1], pt.dan[2] - 1 }, b_saku = { 0, pt.nagame[2] - 0.7 } } do pt[k] = q end
	end
	function B.hai() -- 点呼：呼び終えたら、人の名にだけ返事をする。一度だけ、自分の名にも
		local n = State:GetAttribute("Yobu") or ""
		if n == "" or workspace_() < State:GetAttribute("YobuAt") + X.Kosha.CHAR * 3 + 0.4 then return end
		if X.Kosha.own(n) and tries.own then return end
		if now() > (tries.hai or 0) then tries.hai = now() + 1; if X.Kosha.own(n) then tries.own = true end; key("One") end
	end
	if Stage.n == 8 then
		for k, q in { b_okami = { 2.7, -175.2 }, b_yado = { 2.7, -173.9 }, b_te = { -5.6, -102.9 }, b_kagami = { -6.4, -101.8 }, b_hin1 = { -3.4, -69.4 }, b_hin2 = { 1.2, -69.4 }, b_hin3 = { 5.6, -70.6 }, b_hin4 = { 6.5, -68.5 }, b_nise1 = { -2.2, -35.9 }, b_nise2 = { 2.2, -35.9 } } do pt[k] = q end
	end
	function B.answer(): { number } local l = {}; for i, q in X.Story[8].notes[get("Na")].note do l[i] = q.ok end; return l end
	local heard = nil
	function B.call(plan: any, e: number) -- 鵺の動きを見て、名の札を押す。一度は、違う名を呼ぶ
		local a = plan.attack and C.mobs.nue.attacks[plan.attack]
		if not a or not a.soul or heard == plan.id or e < 0.7 then return end
		heard = plan.id
		local i = table.find(X.Yu.order, a.soul)
		if not tries.boo then tries.boo = true; i = i % 3 + 1 end
		key(({ "One", "Two", "Three" })[i])
	end
	-- 次に行く所。戦っていない時に呼ぶ
	function B.go(x: number, y: number): { number }?
		if Stage.n == 20 then return y < -58 and { 0, -55 } or { 0, -20 } end
		B.x, B.y, B.near = x, y, true
		local s = get("Step")
		if Hud.reading() then if memo == 0 then memo = now() + 1.5 elseif now() > memo then memo = 0; key("Q") end return nil end
		if Stage.n == 30 then -- 序章
			if s == "start" then return use("katana") elseif s == "mizu" then if now() > at then at = now() + 1.5; key("R") end return nil
			elseif s == "kakeru" then X.Dash.sprint = true; return { 0, y < -46 and -42 or -56 }
			elseif s == "hi" then return use("hi" .. Stage.data.shiro) elseif s == "hokora" then return { 0, -0.5 } end
			return { 0, -38 }
		end
		if s == "name" and Stage.n == 6 and not has("dochou") then return use("dochou") end
		if s == "name" then
			local c = Stage.P.name -- 調べる物の無い所まで離れてから、帳面を開く
			if not Hud.note and (x - c[1]) ^ 2 + (y - c[2]) ^ 2 > 0.5 then return { c[1], c[2] } end
			if now() > at then
				at = now() + 1.6
				if DBG then print('帳', x, y, Hud.note, named, get('Clues'), Hud.reading(), Hud.choosing()) end
				if not Hud.note then named = 0; if (B.nameAt or 0) == 0 then B.nameAt = now() end; key("Q")
				else named += 1; key(Stage.n == 6 and named > 1 and "Four" or named % 2 == 1 and "One" or "Two") end -- 二つの候補を、かわるがわる押す。一度は外す
			end
			return nil
		end
		if Stage.n == 2 then
			if s == "start" then return { 0, -110 }
			elseif s == "yard" then for i, k in { "anvil", "rock", "logs" } do if not string.find(get("Traces"), tostring(i)) then return use(k) end end return nil
			elseif s == "hall" then for _, k in { "form", "diary", "diary2" } do if not has(k) then return use(k) end end return nil
			elseif s == "brush" then tries.brush = (tries.brush or 0) + (Hud.choosing() and now() > at and 1 or 0); return use("form", (tries.brush or 0) > 1 and "Two" or "One")
			elseif s == "chant" then return { 0, -44 }
			elseif s == "bell" then
				if get("Bell") > 0 then return nil end
				if not get("Pond") then if not tries.winch then local q = use("winch"); if at > now() then tries.winch = true end; return q end return use("sluice") end
				return use("winch")
			elseif s == "seat" then return use(has("bell") and "seat" or "bell")
			elseif s == "last" then return { 0, 2 } end
			return nil
		end
		if Stage.n == 4 then
			if s == "start" then return { 0, -148 }
			elseif s == "field" then for _, k in { "soba", "haha", "kinu" } do if not has(k) then return use(k) end end return nil
			elseif s == "web" then return { 0, -84 }
			elseif s == "house" then return use("door")
			elseif s == "kura" then return { 0, 37 }
			elseif s == "stair" then return use(has("hi2") and "kuraOut" or "hi2")
			elseif s == "loom" then
				if get("Wave") ~= 0 or get("Crane") > 0 then return nil end
				for _, k in { "cloth", "hi1", "hi3" } do if not has(k) then return use(k) end end
				if not tries.peg then if Hud.choosing() and now() > at then tries.peg = true end; return use("peg", "One") end -- 一度は、間違える
				return use("peg", "Two")
			elseif s == "wish" then
				if not get("Lamp") then return use("andon") end
				if Hud.choosing() and now() > at then tries.wish = (tries.wish or 0) + 1 end
				return use("desk", (tries.wish or 0) > 1 and "Two" or "One")
			elseif s == "last" then return use("ladder") end
			return nil
		end
		if Stage.n == 5 then
			local function once(k: string, q: string, choice: string?): any local p = use(q, choice); if at > now() + 0.8 then tries[k] = true end; return p end
			if get("Wave") ~= 0 and s ~= "talk" then return nil end
			if s == "start" then return { 0, -180 }
			elseif s == "lamp" then
				if get("Light") == 0 then return use("fall") end
				if get("Light") == 1 and not tries.eave then return once("eave", "h1") end -- 一度は、違う軒へ
				return get("Light") == 1 and use("hook") or nil
			elseif s == "door" then return use("door")
			elseif s == "hall" then return { 0, -72 }
			elseif s == "inn" then if not tries.sham then return once("sham", "sham") end return use("hallOut")
			elseif s == "guest" then
				if get("Tea") == 0 then return use("kettle") end
				if not tries.seat then return once("seat", "seat1") end
				return get("Tea") == 1 and use("seat3") or nil
			elseif s == "mirror" then
				if y < 5 then return use("roomOut") end
				if not tries.mir then return once("mir", "mir2") end
				return not get("Snow") and use("mir6") or nil
			elseif s == "snow" then return use("oka")
			elseif s == "last" then return use("call", B.told == 2 and "Two" or "One") end
			return nil
		end
		if Stage.n == 6 then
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
			elseif s == "last" then if (x) ^ 2 + (y - 98.6) ^ 2 < 1 then use("dochou") end; return { 0, 98.6 } end
			return nil
		end
		if Stage.n == 24 then
			if s ~= "start" and get("Wave") ~= 0 then return nil end
			local K = X.Kyoku
			if s == "start" then
				if DBG and now() % 2 < 0.02 then print("渡り", string.format("%.2f %.2f", x, y), get("Fu"), tries.fumen, tries.ochi, Hud.reading(), B.stuck) end
				if not tries.fumen then local was = at; local q = use("b_fumen"); if at ~= was then tries.fumen = true end; return q end
				if Hud.reading() then if now() > at then at = now() + 0.7; key("Q") end return nil end
				if not tries.ochi and y > K.RET[2] - 0.2 then tries.ochi = true end
				for r, q in K.RET do
					local w = K.x(K.maru(get("Fu"), r)); if r == 2 and not tries.ochi then w = w > 0 and w - 0.8 or w + 0.8 end -- 一度は、ちがう板
					if y < q - 0.95 then return { w, q - 0.8 } elseif y < q + 0.72 then return { math.abs(x - w) < 0.12 and x or w, q + 0.95 } end
				end
				return { 0, pt.oku[2] - 1.2 }
			elseif s == "hikae" then
				if get("Do") then return { 0, -97 } end
				if not tries.ban then local was = at; local q = use("b_ban"); if at ~= was then tries.ban = true end; return q end
				local keep = tries.hazu and get("Hyo") or get("Hyo") % 3 + 1 -- 一度は、ちがう箱を残す
				for i = 1, 3 do if i ~= keep and string.sub(get("Tome"), i, i) ~= "1" then return use("b_hako" .. i) end end
				tries.hazu = true
				return nil
			elseif s == "piano" then
				if Hud.kagi then
					if now() > at then at = now() + 0.6; tries.osu = (tries.osu or 0) + 1; local l = { 3, 1, 3, 5, 4, 2, 1, 1 }; key(({ "One", "Two", "Three", "Four", "Five" })[l[tries.osu] or 1]) end
					return nil
				end
				if not has("gakufu") then return use("b_gaku") end
				return use("b_piano")
			elseif s == "kotae" then if Hud.choosing() and now() > at then at = now() + 1; key("One") end return nil
			elseif s == "kami" then return not has("uta") and use("b_kami") or nil
			elseif s == "kaeri" then return use("b_sho") end
			return nil
		end
		if Stage.n == 23 then
			if s ~= "start" and get("Wave") ~= 0 then return nil end
			if s == "start" then
				local D = X.Dan13
				if not has("toban") and get("Kai") == 0 and y < -211 then return use("b_toban") end
				if y > -202 + 1.2 then return { 0, -199.4 } end
				if y > -208.5 and tries.fumu and D.at(y) + 1 == D.atari[get("Kai") + 1] and now() > at then at = now() + 0.8; key("Q"); return nil end -- 一度目は、踏む
				if y > D.y0 - 1 then tries.up = true elseif tries.up then tries.fumu = true end
				return now() > at and { 0, -199.4 } or nil
			elseif s == "kagami" then
				if has("kaga") then return nil end
				if not tries.hari then local was = at; local q = use("b_hari"); if at ~= was then tries.hari = true end; return q end
				local k = get("Kaga"); if not tries.kaga then k = k % 3 + 1 end -- 一度は、違う鏡
				local was = at; local q = use("b_kaga" .. k); if at ~= was then tries.kaga = true; at += 1.5 end
				return q
			elseif s == "tobi" then return { 0, -106 }
			elseif s == "ban" then return use("b_ban")
			elseif s == "kaidan" then return use("b_to")
			elseif s == "last" then return { 0, 256 }
			elseif s == "kotae" then if Hud.choosing() and now() > at then at = now() + 1; key("One") end return nil
			elseif s == "ita" then return not has("ita") and use("b_ita") or nil
			elseif s == "nagame" then return use("b_saku") end
			return nil
		end
		if Stage.n == 21 then
			if s == "kane" then tries.go = true end
			if get("Wave") ~= 0 then return nil end
			if s == "start" then return has("geta") and { 0, -145.7 } or use("b_geta")
			elseif s == "seki" then
				if get("Motsu") == "1" then
					if y > -106 then return use("b_modoru") end
					if not tries.seki then local was = at; local q = use("b_seki2"); if at ~= was then tries.seki = true end; return q end -- 一度は、間違える
					return use("b_seki1")
				end
				return use(y > -106 and "b_hami" or "b_to")
			elseif s == "deru" then return use("b_to")
			elseif s == "shitsu" then return use("b_shitsu")
			elseif s == "shashin" then
				if has("utsu") then return nil end
				if Hud.note then
					if now() > at then at = now() + 1.5; if tries.utsu then X.Act("utsu:1-3") else tries.utsu = true; X.Act("utsu:2-2") end end
					return nil
				end
				return use("b_kao")
			elseif s == "hoso" then
				if has("kane") then return nil end
				local n = get("Kane")
				if n >= 4 and tries.go then return nil end -- 一度目は五つ、二度目は四つ
				return use("b_kane")
			elseif s == "last" then return { 0, -195.5 }
			elseif s == "ie" then return not has("haha") and use("haha") or nil
			elseif s == "hokora" then return not has("henji") and use("b_hokora", "One") or nil
			elseif s == "edo" then return use("b_taore") end
			return nil
		end
		if Stage.n == 8 then
			local WORD = { "One", "Two", "Three", "Four" }
			if s == "start" then return { 0, -174 }
			elseif s == "choba" then return use(has("okami") and "b_yado" or "b_okami")
			elseif s == "rouka" then
				if get("Wave") ~= 0 then return nil end
				if y < -160 then return pt.guchi end
				local w = get("Way")
				if not tries.miss then if y > -130 or math.abs(x) > 7 then tries.miss = true end; for _, k in X.Yu.WAYS do if k ~= w then w = k; break end end end -- 一度は、間違える
				local e = X.Yu.exits[w]
				if math.abs(x) > 2 and w == "F" or y < -144 then return { 0, -140.0 - (y < -144 and 2 or 0) } end
				return { pt.tsuji[1] + e[1], pt.tsuji[2] + e[2] }
			elseif s == "yudono" then
				if not has("tekagami") then return use("b_te") end
				for i = 1, 2 do if not string.find(get("Sen"), tostring(i)) then return use("sen" .. i) end end
				return get("Kumori") and use("b_kagami") or nil
			elseif s == "kyaku" then
				for i = 1, 4 do local k = "b_hin" .. i; if not tries[k] then local was = at; local q = use(k); if at ~= was then tries[k] = true end; return q end end
				if Hud.note then
					if now() > at then
						at = now() + 1.4
						for _, w in X.Yu.words do key(WORD[tries.wake and w.of or 1]) end
						key("Four"); tries.wake = true
					end
					return nil
				end
				return use("fuda")
			elseif s == "futari" then
				local good = "b_nise" .. get("Nise")
				if Hud.choosing() and now() > at then tries.q = (tries.q or 0) + 1 end
				return use(good, tries.q == 1 and "One" or tries.q == 2 and "Three" or "Four")
			elseif s == "you" then return not has("you") and use("you") or nil
			elseif s == "last" then return { 0, 33 } end
			return nil
		end
		if Stage.n == 7 then
			if get("Wave") ~= 0 then return nil end
			if s == "start" then return { 0, -186 }
			elseif s == "mura" then return use("namie")
			elseif s == "shio" then -- 一度は、満ちている時に渡ろうとする
				local open = X.Umi.open(workspace_())
				if Hud.choosing() and now() > at then if open then tries.shio = 9 elseif not tries.shio then tries.shio = 1 else return nil end end
				return use("shell", "One")
			elseif s == "watari" then return { 0, -110 }
			elseif s == "haka" then return { 0, -66 }
			elseif s == "fune" then return { pt.fune[1], pt.fune[2] }
			elseif s == "todai" then return use("door")
			elseif s == "toma" then
				if not has("nisshi") then return use("nisshi") end
				local q = get("Hi")
				if #q >= 3 then return nil end
				if #q == 0 and now() > at and Hud.choosing() then tries.hi = (tries.hi or 0) + 1 end
				local word = (tries.hi or 0) <= 1 and "LLL" or "SLS" -- 一度は、間違える
				return use("hi", string.sub(word, #q + 1, #q + 1) == "S" and "One" or "Two")
			elseif s == "last" then if y > 120 then return use("ana") end return { 0, 30 } end
			return nil
		end
		if s == "start" then return { 0, -122 }
		elseif s == "loft" then return use("boat")
		elseif s == "inside" then return use(not has("form") and "form" or get("Crank") == 0 and "crank" or "window")
		elseif s == "wheel" then return use("wheel1")
		elseif s == "boat" then return { 0, -90 }
		elseif s == "mud" then return { 0, -52 }
		elseif s == "smithy" then return use(not has("anvil") and "anvil" or "forge")
		elseif s == "low" then return use("wheel2")
		elseif s == "bells" then
			local n = get("Rung") == "" and 0 or #string.split(get("Rung"), ",")
			if n == 1 and not tries.suzu then local q = use("suzu_suisha"); if at > now() + 0.8 then tries.suzu = true end; return q end
			local k = ({ "yanagi", "hashi", "ido", "yashiro" })[n + 1]
			return k and use("suzu_" .. k) or nil
		elseif s == "last" then return use("well") end
		return nil
	end
	-- ボスが手の届かない所にいる時
	function B.high(x: number, y: number): { number }?
		B.x, B.y, B.near = x, y, true
		if Stage.n >= 7 then return nil end
		if Stage.n == 2 then return use((x - pt.bangi1[1]) ^ 2 + (y - pt.bangi1[2]) ^ 2 < (x - pt.bangi2[1]) ^ 2 + (y - pt.bangi2[2]) ^ 2 and "bangi1" or "bangi2") end
		if Stage.n == 4 then local c = y < 60 and 40 or 150; local r = y < 60 and 5.5 or 8; local k = math.atan2(y - c, x) + 0.7; return { math.cos(k) * r, c + math.sin(k) * r } end -- 足を止めず、回り込む
		return use("pit_" .. ({ "yanagi", "hashi", "ido", "yashiro" })[get("Verse")])
	end
	return B
end

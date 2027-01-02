--!strict
-- 助け舟：いまの謎で、次に調べる所。サーバー（代わりに進める）と画面（光らせる）が、同じ答えを使う。
-- 返り値 { x, y, what, lx?, ly? }。what: サーバーへ送る言葉（"@…" は特別な進め方）。lx・ly: 光らせる所（x, y と違う時だけ）
-- 歩くだけの段、戦い、話の分かれ道（選ぶ言葉）は、nil
local P = script.Parent
local Stage, Room, House, Path, Trace = require(P:WaitForChild("Stage")) :: any, require(P:WaitForChild("Room")) :: any, require(P:WaitForChild("House")) :: any, require(P:WaitForChild("Path")) :: any, require(P:WaitForChild("Trace")) :: any
local Kosha, Kyoku, Dan13, Yu = require(P:WaitForChild("Kosha")) :: any, require(P:WaitForChild("Kyoku")) :: any, require(P:WaitForChild("Dan13")) :: any, require(P:WaitForChild("Yu")) :: any
local T = { AT = { 30, 60, 90 } } -- 光る・考え方・綴に頼める（同じ所で止まっている秒）
type Q = { x: number, y: number, what: string, lx: number?, ly: number? }
local pt: any = {}
local function to(k: string, what: string?): Q return { x = pt[k][1], y = pt[k][2], what = what or k } end
local function hut(q: { number }, what: string): Q local a, b = Room.at(q[1], q[2]); return { x = a, y = b, what = what } end
local BY: { [number]: (string, (string) -> any, (string) -> boolean, number) -> Q? } = {}
BY[1] = function(s, get)
	if s == "trace" then
		for i, q in Trace.list do if not string.find(get("Traces") or "", tostring(i)) then return { x = q.x, y = q.y, what = "trace" .. i } end end
	elseif s == "fork" then local q = Path.forks[get("Low") or 1]; return { x = q[1], y = q[2], what = "@aruku" }
	elseif s == "hut" then
		local b = get("Bowl")
		return b == 0 and hut(Room.bowl, "bowl") or b == 1 and hut(House.seat[Room.seat], "seat" .. Room.seat) or b == 2 and hut(House.board, "deed") or nil
	elseif s == "axe" then local q = Room.axes[Room.axe]; return { x = q[1], y = q[2], what = "axe" .. Room.axe } end
	return nil
end
BY[2] = function(s, get, has)
	if s == "yard" then for i, k in { "anvil", "rock", "logs" } do if not string.find(get("Traces") or "", tostring(i)) then return to(k, "trace" .. i) end end
	elseif s == "hall" then for _, k in { "form", "diary", "diary2" } do if not has(k) then return to(k) end end
	elseif s == "brush" then return to("form", "brush2")
	elseif s == "bell" and get("Bell") == 0 then return to(get("Pond") and "winch" or "sluice")
	elseif s == "seat" then return to(has("bell") and "seat" or "bell") end
	return nil
end
local SUZU = { "yanagi", "hashi", "ido", "yashiro" }
BY[3] = function(s, get, has)
	if s == "loft" then return to("boat")
	elseif s == "inside" then return not has("form") and to("form") or to(get("Crank") == 0 and "crank" or "window")
	elseif s == "wheel" and get("Crank") == 1 then return to("wheel1")
	elseif s == "smithy" then return not has("anvil") and to("anvil") or to("forge", "drawing")
	elseif s == "low" and get("Water") == "mid" then return to("wheel2")
	elseif s == "bells" then
		local l = get("Rung") or ""
		local k = SUZU[(l == "" and 0 or #string.split(l, ",")) + 1]
		return k and to("suzu_" .. k) or nil
	end
	return nil
end
BY[4] = function(s, get, has)
	if s == "field" then for _, k in { "soba", "haha", "kinu" } do if not has(k) then return to(k) end end
	elseif s == "web" then return to("webout", "@koeru")
	elseif s == "house" then return to("door")
	elseif s == "stair" then return to(has("hi2") and "kuraOut" or "hi2")
	elseif s == "loom" and get("Crane") == 0 then
		for _, k in { "cloth", "hi1", "hi3", "hi2" } do if not has(k) then return to(k) end end
		return to("peg", "peg2")
	elseif s == "wish" and not has("wish") then return not get("Lamp") and to("andon") or to("desk", "wish2") end
	return nil
end
BY[5] = function(s, get, has, y)
	if s == "lamp" and get("Light") ~= 2 then return to(get("Light") == 0 and "fall" or "hook")
	elseif s == "door" then return to("door")
	elseif s == "inn" then return to(has("sham") and "hallOut" or "sham")
	elseif s == "guest" and get("Tea") ~= 2 then return to(get("Tea") == 0 and "kettle" or "seat3")
	elseif s == "mirror" and not get("Snow") then return to(y < 5 and "roomOut" or "mir6")
	elseif s == "snow" then return to("oka") end
	return nil
end
BY[6] = function(s, get, has)
	if s == "sato" then return not has("ro") and to("smith") or not has("dango") and to("tea") or to("bell")
	elseif s == "door" or s == "zenOut" or s == "hole" then return to(s)
	elseif s == "zen" then return to("zen", "sit")
	elseif s == "rooms" then return to(string.sub(get("Odd") or "", 1, 1) == "R" and "fuR" or "fuL")
	elseif s == "kane" then return to("bell2")
	elseif s == "name" and not has("dochou") then return to("dochou") end
	return nil
end
BY[7] = function(s, get, has)
	if s == "mura" then return to("namie")
	elseif s == "shio" then return to("shell", has("kui") and "wataru" or "kui")
	elseif s == "fune" then return to("fune", "mizu")
	elseif s == "todai" then return to("door", "agaru")
	elseif s == "toma" then
		if not has("nisshi") then return to("nisshi") end
		local n = #(get("Hi") or "")
		return n < 3 and to("hi", n == 1 and "hiL" or "hiS") or nil
	end
	return nil
end
BY[8] = function(s, get, has)
	if s == "choba" then return to(has("okami") and "yado" or "okami")
	elseif s == "rouka" then local e = Yu.exits[get("Way") or "F"]; return { x = pt.tsuji[1] + e[1], y = pt.tsuji[2] + e[2], what = "@aruku" }
	elseif s == "yudono" then
		if not has("tekagami") then return to("tekagami") end
		for i = 1, 2 do if not string.find(get("Sen") or "", tostring(i)) then return to("sen" .. i) end end
		return get("Kumori") and to("kagami") or nil
	elseif s == "kyaku" and not has("wake") then
		local w = "wake:"
		for _, q in Yu.words do w ..= tostring(q.of) end
		return to("fuda", w)
	elseif s == "futari" and (get("Nise") or 0) > 0 then local i = get("Nise"); return { x = i == 1 and -2.2 or 2.2, y = -34.6, what = "nise" .. i }
	elseif s == "you" and not has("you") then return to("you") end
	return nil
end
BY[21] = function(s, get, has, y)
	if s == "start" and not has("geta") then return { x = -3.9, y = -148.9, what = "geta" }
	elseif s == "seki" then
		if get("Motsu") == "1" then
			local q = Kosha.seats[Kosha.seat]
			if y > -106 then return { x = q[1], y = q[2], what = "seki" .. Kosha.seat, lx = 1.1, ly = -94.9 } end
			return { x = q[1], y = q[2], what = "seki" .. Kosha.seat }
		end
		local q = to("hami")
		if y < -106 then q.lx, q.ly = pt.kyosi[1] + 0.5, pt.kyosi[2] end
		return q
	elseif s == "deru" then return to("kyosi", "to")
	elseif s == "shitsu" then return { x = 0, y = -62.6, what = "shitsu" }
	elseif s == "shashin" and not has("utsu") then return to("kao", "utsu:" .. Kosha.gap[1] .. "-" .. Kosha.gap[2])
	elseif s == "hoso" and not has("kane") and get("Kane") < Kosha.bells then return to("kane")
	elseif s == "ie" and not has("haha") then return to("haha")
	elseif s == "hokora" and not has("henji") then return to("hokora", "henji")
	elseif s == "edo" then return to("taore") end
	return nil
end
BY[23] = function(s, get, has)
	if s == "start" then return { x = 0, y = -200, what = "koeru", lx = 0, ly = Dan13.mid(Dan13.atari[math.min(get("Kai"), Dan13.kai - 1) + 1]) }
	elseif s == "kagami" and not has("kaga") then return to("kaga" .. get("Kaga"))
	elseif s == "ban" then return to("ban", "fuda")
	elseif s == "kaidan" then return to("to")
	elseif s == "ita" and not has("ita") then return to("dan", "ita") end
	return nil
end
BY[24] = function(s, get, has)
	if s == "start" then return { x = 0, y = 230, what = "watatta", lx = Kyoku.x(Kyoku.maru(get("Fu") or "3", 1)), ly = Kyoku.RET[1] }
	elseif s == "hikae" and not get("Do") then
		local t = get("Tome") or "000"
		for i = 1, 3 do if (string.sub(t, i, i) == "1") ~= (i ~= get("Hyo")) then return to("hako" .. i) end end -- 違う箱を止めていたら、それも戻す
	elseif s == "piano" then return to("piano", has("gakufu") and "hiita" or "gakufu")
	elseif s == "kami" and not has("uta") then return to("dan", "kami")
	elseif s == "kaeri" then return to("sho") end
	return nil
end
BY[30] = function(s) -- 序章：白紙の提灯
	if s == "start" then return to("katana") elseif s == "hi" then return to("hi" .. Stage.data.shiro) end
	return nil
end
-- y: 立っている奥行き（m）。部屋が離れている章で、どちらの部屋にいるかを見る
function T.next(s: string, get: (string) -> any, y: number): Q?
	local f = BY[Stage.n]
	pt = Stage.path.pt
	if not f then return nil end
	local l = string.split(get("Clues") or "", ",")
	return f(s, get, function(k: string): boolean return table.find(l, k) ~= nil end, y)
end
return T

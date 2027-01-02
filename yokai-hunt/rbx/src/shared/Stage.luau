--!strict
-- いま遊んでいる章。道の形・地面の高さ・霧の壁・段階ごとの戻り先を、章ごとにまとめる。
-- サーバーは最初の一人の行き先から、画面は State の Chapter から決める
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, Rules = require(Shared:WaitForChild("Config")), require(Shared:WaitForChild("Rules"))
local Yu = require(Shared:WaitForChild("Yu"))
local M = C.M
local Stage = { n = 1, path = require(Shared:WaitForChild("Path")) :: any, P = C.path :: any, data = nil :: any }
Stage.last = 6
Stage.ids = { "yakusoku", "iginashi", "futarizen", "itonoie", "shiranuga", "uranosato" }
Stage.name = { { "第一章　約束", "霧竹の森" }, { "第二章　異議なし", "鐘なし山" }, { "第三章　二人分の膳", "沈み沼" }, { "第四章　糸の家", "蚕の谷" }, { "第五章　知らぬが花", "灯籠の花街" }, { "第六章　裏ノ里", "名の無い里" } }
Stage.next = { { "第二章　異議なし", "鐘なし山" }, { "第三章　二人分の膳", "沈み沼" }, { "第四章　糸の家", "蚕の谷" }, { "第五章　知らぬが花", "灯籠の花街" }, { "第六章　裏ノ里", "名の無い里" }, { "第七章　覚えていた村", "忘れ浜" } }
Stage.going = { "霧竹の森へ", "鐘なし山へ", "沈み沼へ", "蚕の谷へ", "花街へ", "裏ノ里へ" }
Stage.scene = { "load_torii", "load_stair", "load_marsh", "load_silk", "load_hana", "load_ura" } -- 行き先の景色（読み込みの絵）
Stage.foes = { { "katashiro", "gaki", "karakasa", "kamaitachi", "oni" }, { "mokugyo", "karasu", "datara", "tengu" }, { "kappa", "dorotabo", "gama", "ushioni" }, { "momen", "ningyo", "tsuchigumo", "jorogumo" }, { "chochin", "shamisen", "oboro", "honeonna" }, { "nunobito", "teshoji", "yanushi", "gashadokuro" } } -- 出る妖怪（終わりが大物）
Stage.boss = { "oni", "tengu", "ushioni", "jorogumo", "honeonna", "gashadokuro" }
Stage.soul = { "弥助", "円慶", "小夜", "お絹", "志乃", "名の無い人々" }
Stage.steps = { {}, {
	-- 倒れた時に戻る所（m）
	start = { 0, -162 }, yard = { 0, -112 }, forge = { 0, -103 }, hall = { 0, -56 }, brush = { 0, -56 }, chant = { 0, -56 }, bell = { 0, -36 }, crows = { 0, -36 }, seat = { -2, -44 }, name = { -4, -44 }, last = { 0, -34 }, boss = { 0, -1 }, purge = { 0, -1 },
	gates = {
		{ x = 0, y = -78.5, yaw = 0, on = { start = true, yard = true, forge = true }, ax = "y+", lim = -79.5 },
		{ x = 0, y = -30, yaw = 0, on = { hall = true, brush = true, chant = true, bell = true, crows = true, seat = true, name = true }, ax = "y+", lim = -31.5, low = -34, side = 4 },
		{ x = 0, y = -4.4, yaw = 0, on = { boss = true, purge = true }, ax = "y-", lim = -2.6, from = -12 },
	},
}, {
	start = { 0, -158 }, loft = { 7, -117 }, inside = { -69, -118 }, wheel = { 4, -118 }, wade = { 4, -120 }, boat = { 0, -101 }, gama = { 0, -99 }, mud = { 0, -66 }, smithy = { 0, -58 }, low = { 2, -46 }, bells = { 0, -34 }, name = { 0, -23 }, last = { 0, -23 }, down = { 0, 118 }, boss = { 0, 118 }, purge = { 0, 118 },
	gates = {
		{ x = 0, y = -108, yaw = 0, on = { start = true, loft = true, inside = true, wheel = true, wade = true }, ax = "y+", lim = -109.2, side = 9 },
		{ x = 0, y = -71.6, yaw = 0, on = { boat = true, gama = true }, ax = "y+", lim = -72.4 },
		{ x = 0, y = -38.6, yaw = 0, on = { mud = true, smithy = true, low = true }, ax = "y+", lim = -39.6, side = 5 },
	},
}, {
	start = { 0, -160 }, field = { 0, -149 }, momen = { 0, -149 }, web = { 0, -123.4 }, house = { 0, -82 }, kura = { 0, 27 }, dig = { 0, 27.5 }, stair = { 0, 48 }, loom = { 0, 77.6 }, doll = { 0, 77.6 }, wish = { 1.4, 80 }, name = { 1.4, 80 }, last = { 3.6, 85 }, down = { 0, 137 }, boss = { 0, 137 }, purge = { 0, 137 },
	gates = {
		{ x = 0, y = -130.6, yaw = 0, on = { start = true, field = true, momen = true }, ax = "y+", lim = -131.6, side = 9 },
	},
}, {
	start = { 0, -199 }, street = { 0, -178 }, lamp = { 0, -166 }, shami = { 0, -146 }, door = { 0, -133 }, hall = { 0, -84.6 }, oboro = { 0, -80 }, inn = { 0, -52 }, guest = { 0, -16.4 }, talk = { 0, -16.4 }, mirror = { 0, 17.4 }, snow = { 0, 34 }, name = { 0, 83.6 }, last = { 0, 85 }, down = { 0, 88 }, boss = { 0, 90 }, purge = { 0, 90 },
	gates = {},
}, {
	start = { 0, -230.6 }, sato = { 0, -218 }, ura = { -1, -205 }, door = { 0, -190 }, zen = { 0, -131 }, rise = { 0, -113 }, zenOut = { 0, -111 }, nuke = { 0, -111 }, rooms = { 0, -70.4 }, rouka = { 0, -36 }, nushi = { 0, 19.6 }, kane = { 0, 21 }, hole = { 0, 21 }, name = { 0, 95 }, last = { 0, 95 }, down = { 0, 96 }, boss = { 0, 95 }, purge = { 0, 95 },
	gates = {},
} } :: { any }
-- 七章。Config.ch7 を立てるまでは、どこにも出さない
if (C :: any).ch7 then
	Stage.last = 7
	Stage.ids[7], Stage.name[7], Stage.going[7], Stage.scene[7] = "wasurehama", { "第七章　覚えていた村", "忘れ浜" }, "忘れ浜へ", "load_hama"
	Stage.foes[7], Stage.boss[7], Stage.soul[7] = { "funayurei", "bakegani", "isonade", "umibozu" }, "umibozu", "灘吉"
	Stage.steps[7] = {
		start = { 0, -208 }, mura = { 0, -184 }, shio = { 0, -156 }, watari = { 0, -149 }, funa = { 0, -108 }, iso = { 0, -108 }, haka = { 0, -84 }, kani = { 0, -72 }, fune = { 2, -66 }, todai = { 1, -30 }, toma = { 0.2, 169.6 }, reply = { 0.2, 169.6 }, name = { 0.2, 169.6 }, last = { 0, -10 }, boss = { 0, 31 }, purge = { 0, 34 },
		gates = {
			{ x = 0, y = -149.4, yaw = 0, on = { start = true, mura = true, shio = true }, ax = "y+", lim = -150.4, side = 9 },
			{ x = 0, y = -81.4, yaw = 0, on = { watari = true, funa = true, iso = true }, ax = "y+", lim = -82.4, side = 9 },
			{ x = 0, y = -47.4, yaw = 0, on = { haka = true, kani = true, fune = true }, ax = "y+", lim = -48.6, side = 9 },
			{ x = 0, y = -7.4, yaw = 0, on = { todai = true }, ax = "y+", lim = -8.6, side = 6 },
		},
	}
end
-- 八章。Config.ch8 を立てるまでは、どこにも出さない
if (C :: any).ch8 then
	Stage.last = 8
	Stage.ids[8], Stage.name[8], Stage.going[8], Stage.scene[8] = "yukemuri", { "第八章　湯けむりの客", "霧の湯治宿" }, "霧の湯治宿へ", "load_yu"
	Stage.next[7] = Stage.name[8]
	Stage.next[8] = { "一章　席のない教室", "およう編　霧の校舎" } -- 章の終わりの「つづく」。無いと、そこで止まる
	Stage.foes[8], Stage.boss[8], Stage.soul[8] = { "akaname", "bakedanuki", "ungaikyo", "nue" }, "nue", "澪・源次・おたま"
	Stage.steps[8] = {
		start = { 0, -206 }, choba = { 0, -174.6 }, rouka = { 0, -146 }, yudono = { 0, -106.8 }, tanuki = { 0, -105.6 }, kyaku = { 0, -73.4 }, futari = { 0, -42.4 }, kagami = { 0, -42 }, you = { 0, -16.4 }, name = { 0, -16 }, last = { 0, 27 }, boss = { 0, 28.4 }, purge = { 0, 28.4 },
		gates = {},
	}
end
-- 予告だけの章。before の章を終えた人の、狩りの画面と章の終わりに出す。遊べるようになったら、章の並びに入れて、ここから消す
Stage.soon = {} :: { any }
if (C :: any).ch8 then table.insert(Stage.soon, { n = 109, before = 8, name = { "第九章　三十一軒目", "灯ノ里" }, scene = "bg_sato", mark = "近日開幕", say = { "灯ノ里の家は、三十軒。", "門の提灯は、三十一。", "一つ多い灯りは、どこへ帰るのか。" } }) end
if (C :: any).yo1 and not (C :: any).yo2 then table.insert(Stage.soon, { n = 202, before = 21, yoko = true, name = { "二章　十三段目", "霧の校舎" }, scene = "load_y1", mark = "近日開幕", say = { "昼に数えると、十二段。", "夜の階段は、十三段ある。", "一段多いのは、だれの分か。" } }) end
if (C :: any).yo3 then table.insert(Stage.soon, { n = 204, before = 24, yoko = true, name = { "四章　赤い電話", "霧の商店街" }, scene = "load_y1", mark = "近日開幕", say = { "夕焼けのまま、時の止まった商店街。", "歩く先々で、赤い電話が鳴る。", "出てもよいのは、どの電話か。" } }) end
if (C :: any).yo2 and not (C :: any).yo3 then table.insert(Stage.soon, { n = 203, before = 23, yoko = true, name = { "三章　弾く人のいない曲", "霧の校舎" }, scene = "load_y1", mark = "近日開幕", say = { "夜の音楽室で、ピアノが鳴る。", "同じ所で、いつも、止まる。", "その続きを、だれが知っているのか。" } }) end
function Stage.ahead(n: number): any for _, s in Stage.soon do if s.n == n then return s end end; return nil end -- その番号の予告
function Stage.after(n: number): any for _, s in Stage.soon do if s.before == n then return s end end; return nil end -- その章の次の予告
-- 陽子編一章。章の並び（ids）には入れない。Config.yo1 を立てるまでは、どこにも出さない
Stage.yo1 = 21
if (C :: any).yo1 then
	local n = Stage.yo1
	Stage.name[n], Stage.going[n], Stage.scene[n] = { "一章　席のない教室", "およう編　霧の校舎" }, "霧の校舎へ", "load_y1"
	Stage.next[n] = { "第一章　約束", "霧竹の森" }
	Stage.foes[n], Stage.boss[n], Stage.soul[n] = { "yotsuashi", "kageboshi", "tenko" }, "tenko", ""
	Stage.steps[n] = {
		start = { 1, -153.4 }, seki = { 3.6, -122.2 }, deru = { 3.6, -122.2 }, rouka = { 0, -94.6 }, shitsu = { 0, -70 }, shashin = { 1.2, -46.6 }, kage = { 0, -94.6 }, hoso = { 1.2, -28.4 }, kane = { 0, -94.6 }, last = { 0, -201 }, boss = { 0, -200 }, shizu = { 0, -198 }, ie = { 1.2, 44 }, hokora = { -0.6, 72 }, edo = { 0, 137.5 }, hiku = { 0, 138.5 },
		gates = {},
	}
end
-- 陽子編二章。Config.yo2 を立てるまでは、どこにも出さない
Stage.yo2 = 23
if (C :: any).yo2 then
	local n = Stage.yo2
	Stage.name[n], Stage.going[n], Stage.scene[n] = { "二章　十三段目", "およう編　霧の校舎" }, "霧の校舎へ", "load_y1"
	Stage.next[Stage.yo1] = Stage.name[n]
	Stage.next[n] = { "三章　弾く人のいない曲", "およう編　霧の校舎" }
	Stage.foes[n], Stage.boss[n], Stage.soul[n] = { "uwabaki", "tobibako", "dankazoe" }, "dankazoe", ""
	Stage.steps[n] = {
		start = { 0, -211 }, rouka = { 0, -180.5 }, kagami = { 0, -139.2 }, tobi = { 0, -113 }, ban = { 0, -86.2 }, kaidan = { 0, -86.2 }, last = { 0, 251.6 }, boss = { 0, 252.4 }, kotae = { 0, 252.4 }, ita = { 0, 256 }, nagame = { 0, 258 }, hiku = { 0, 268 },
		gates = {},
	}
end
-- 陽子編三章。Config.yo3 を立てるまでは、どこにも出さない
Stage.yo3 = 24
if (C :: any).yo3 then
	local n = Stage.yo3
	Stage.name[n], Stage.going[n], Stage.scene[n] = { "三章　弾く人のいない曲", "およう編　霧の校舎" }, "霧の校舎へ", "load_y1"
	Stage.next[Stage.yo2] = Stage.name[n]
	Stage.next[n] = { "四章　赤い電話", "およう編　霧の商店街" }
	Stage.foes[n], Stage.boss[n], Stage.soul[n] = { "onpumushi", "yopiano" }, "yopiano", ""
	Stage.steps[n] = {
		start = { 0, 191.4 }, rouka = { 0, -152.2 }, hikae = { 0, -105.2 }, oomushi = { 0, -105.2 }, piano = { 0, -66.9 }, last = { 0, -65.4 }, boss = { 0, -66 }, kotae = { 0, -65 }, kami = { 0, -64 }, kaeri = { 0, -127.2 }, hiku = { 0, -139 },
		gates = {},
	}
end
-- 陽子編の章（番号の並び）。key: 終えた印の名
Stage.yoko = {} :: { number }
if (C :: any).yo1 then table.insert(Stage.yoko, Stage.yo1) end
if (C :: any).yo2 then table.insert(Stage.yoko, Stage.yo2) end
if (C :: any).yo3 then table.insert(Stage.yoko, Stage.yo3) end
function Stage.isYoko(n: any): boolean return n == Stage.yo1 or n == Stage.yo2 or n == Stage.yo3 end
-- 催しの討伐の舞台。章とは別の番号に置き、章の並び（ids）には入れない
Stage.raid = 20
do
	local n = Stage.raid
	Stage.name[n], Stage.going[n], Stage.scene[n] = { "正月の討伐", "大獅子" }, "雪の参道へ", "load_sando"
	Stage.foes[n], Stage.boss[n], Stage.soul[n] = { "shishi" }, "shishi", ""
	Stage.steps[n] = { start = { 0, -149 }, boss = { 0, -36 }, purge = { 0, -14 }, gates = {} }
end
-- 序章「白い着物」。初めての人だけが、里へ着く前に通る。書き物からも遊べる。章の並び（ids）には入れない
Stage.jo = 30
if (C :: any).jo then
	local n = Stage.jo
	Stage.name[n], Stage.going[n], Stage.scene[n] = { "白い着物", "序章　霧の竹林" }, "霧の中へ", "load_torii"
	Stage.foes[n], Stage.boss[n], Stage.soul[n] = { "gaki" }, "gaki", ""
	Stage.steps[n] = {
		start = { 0, -70 }, kakeru = { 0, -49 }, kiru = { 0, -44 }, tame = { 0, -40 }, yoke = { 0, -40 }, mikiri = { 0, -40 }, mizu = { 0, -40 }, mure = { 0, -36 }, hi = { 0, -24 }, hokora = { 0, -15 }, taoreru = { 0, -2 },
		gates = {
			{ x = 0, y = -25.6, yaw = 0, on = { start = true, kakeru = true, kiru = true, tame = true, yoke = true, mikiri = true, mizu = true, mure = true }, ax = "y+", lim = -26.4, side = 5 },
			{ x = 0, y = -13.2, yaw = 0, on = { hi = true }, ax = "y+", lim = -15.0, side = 9 },
		},
	}
end
-- 百灯の塔。階は State の Floor。章の並び（ids）には入れない
Stage.tou = 40
if (C :: any).tou then
	local n = Stage.tou
	Stage.name[n], Stage.going[n], Stage.scene[n] = { "百灯の塔", "灯ノ里" }, "百灯の塔へ", "load_torii"
	Stage.foes[n], Stage.boss[n], Stage.soul[n] = { "kamaitachi", "tengu", "ushioni", "jorogumo", "honeonna" }, "honeonna", ""
	Stage.steps[n] = { start = { 0, -9 }, kai = { 0, -9 }, shu = { 0, 111 }, aki = { 0, -9 }, yabure = { 0, -9 }, gates = {} }
end
-- 終えた印の名。章は章の名、討伐は催しの名
function Stage.key(n: number): string return n == Stage.raid and "raid_shishi" or n == Stage.yo1 and "yo1" or n == Stage.yo2 and "yo2" or n == Stage.yo3 and "yo3" or n == Stage.jo and "jo" or n == Stage.tou and "tou" or Stage.ids[n] end
-- 章を選ぶ。二度呼んでもよい
function Stage.use(n: number)
	n = Stage.steps[n] and n or 1
	if Stage.n == n then return end
	Stage.n = n
	Stage.data = n > 1 and require(Shared["Stage" .. n]) or nil
	Stage.path = Stage.data or require(Shared.Path)
	Stage.P = n > 1 and Stage.steps[n] or C.path
	if n == Stage.tou then (require(Shared.Tou) :: any).move() end -- 主の戦う所を、塔の中へ
end
-- その章へ行けるか。cleared: 終えた章（, 区切り）
function Stage.open(n: number, cleared: any, admin: any): boolean
	if n == Stage.tou then return Stage.steps[n] ~= nil and (admin == true or table.find(string.split(tostring(cleared or ""), ","), Stage.ids[1]) ~= nil) end
	if n == Stage.yo1 then return Stage.name[n] ~= nil and (admin == true or table.find(string.split(tostring(cleared or ""), ","), Stage.ids[8] or "-") ~= nil) end
	if n == Stage.yo2 then return Stage.name[n] ~= nil and (admin == true or table.find(string.split(tostring(cleared or ""), ","), "yo1") ~= nil) end
	if n == Stage.yo3 then return Stage.name[n] ~= nil and (admin == true or table.find(string.split(tostring(cleared or ""), ","), "yo2") ~= nil) end
	if n == 1 or admin == true then return n <= Stage.last end
	return n <= Stage.last and table.find(string.split(tostring(cleared or ""), ","), Stage.ids[n - 1]) ~= nil
end
-- いちばん先まで終えた章（0 = まだ）
function Stage.done(cleared: any): number
	local l, k = string.split(tostring(cleared or ""), ","), 0
	for i, id in Stage.ids do if table.find(l, id) then k = i end end
	return k
end
function Stage.of(id: any): number return id == "tou" and Stage.steps[Stage.tou] and Stage.tou or id == "jo" and Stage.steps[Stage.jo] and Stage.jo or id == "raid_shishi" and Stage.raid or id == "yo1" and Stage.steps[Stage.yo1] and Stage.yo1 or id == "yo2" and Stage.steps[Stage.yo2] and Stage.yo2 or id == "yo3" and Stage.steps[Stage.yo3] and Stage.yo3 or table.find(Stage.ids, id) or 1 end
-- 地面の高さ（m）。どの舞台も、奥行きだけで決まる
function Stage.h(y: number): number
	local d = Stage.data
	if not d then return 0 end
	local q = d.high
	if y <= q[1][1] then return q[1][2] end
	for i = 2, #q do
		local a, b = q[i - 1], q[i]
		if y <= b[1] then return a[2] + (b[2] - a[2]) * (y - a[1]) / (b[1] - a[1]) end
	end
	return q[#q][2]
end
-- 浮いた畳の上なら、その分だけ高い（m）
function Stage.lift(x: number, y: number): number
	local l = Stage.data and (Stage.data :: any).shima
	return l and Yu.dry(l, x, y) and 0.22 or 0
end
-- 世界の Z（stud）から、地面の Y（stud）
function Stage.y(z: number): number return Stage.data and Stage.h(z / M) * M or 0 end
function Stage.at(x: number, y: number, z: number?): Vector3 return Vector3.new(-x, Stage.h(y) + (z or 0), y) * M end
-- 立てる所へ戻す（道の外・霧の壁）
function Stage.keep(x: number, y: number, m: number, step: string?): (number, number)
	x, y = Rules.keep(Stage.path, x, y, m)
	if step then x, y = Rules.gate(Stage.P, step, x, y) end
	return x, y
end
return Stage

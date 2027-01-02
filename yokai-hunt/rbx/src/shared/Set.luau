--!strict
-- 舞台の並べ方。サーバーが狩り場を組む時と、書き物で昔の場面を見直す時（各自の画面だけに組む）で、同じ物を使う
local Shared = script.Parent
local C, A, Path, House, Rules = require(Shared.Config), require(Shared.Arena), require(Shared.Path) :: any, require(Shared.House) :: any, require(Shared.Rules)
local M, Room = C.M, require(Shared.Room) :: any
local Set = {}
local PAIR = { Torii = "ToriiDark", Bamboo0 = "Leaves0", Bamboo1 = "Leaves1", Bamboo2 = "Leaves2", StumpBig = "StumpBigTop", StumpA = "StumpATop", StumpB = "StumpBTop", StumpC = "StumpCTop", Jizo = "JizoBib", Logs = "LogsTop", Axe = "AxeHead" }
local function at(x: number, y: number, z: number): Vector3 return Vector3.new(-x, z, y) * M end
-- 読み込む模型の組
function Set.kits(ch: number): { string } if ch == 30 then return { "arena", "path", "village" } end; if ch == 6 then return { "arena", "path", "village", "stage6" } end return ch > 1 and { "arena", "path", "stage" .. ch } or { "arena", "path", "house" } end
-- その章だけに出る人
function Set.folk(ch: number): { string } if ch == 30 or ch == 40 then return {} elseif ch == 21 then return { "yoko", "oboro_hito", "haha" } elseif ch == 23 then return { "yoko" } end return ({ {}, { "enkei", "ryonen" }, { "otaki", "sayo" }, { "okinu", "itono" }, { "shino", "banto" }, { "hatsu", "tsuzuri" }, { "namie", "nadakichi" }, { "tsuzuri", "zenimaru", "okami", "mio", "genji", "otama", "oboro_hito", "yoko" } } :: any)[ch] or {} end
function Set.mesh(more: { any }): any
	local mesh = table.clone(A.mesh) :: any
	for k, v in Path.mesh do mesh[k] = v end
	for _, t in more do for k, v in t.mesh do mesh[k] = v end end
	return mesh
end
-- 章の表: mesh（部品の寸法）, list（置く物）, sets（組）
function Set.of(ch: number): any
	if ch == 6 then -- 裏ノ里：里の家並みを借りて組む
		local V, d = require(Shared.Village) :: any, require(Shared.Stage6) :: any
		local sets = table.clone(V.set)
		for k, v in d.set do sets[k] = v end
		return { mesh = Set.mesh({ V, d }), list = d.list, sets = sets }
	end
	if ch == 30 then local V, d = require(Shared.Village) :: any, require(Shared.Stage30) :: any; return { mesh = Set.mesh({ V }), list = d.list, sets = V.set } end -- 序章：新しい形は無い。里と一章の部品だけで組む
	if ch > 1 then local d = require(Shared["Stage" .. ch]) :: any; return { mesh = Set.mesh({ d }), list = d.list, sets = d.set } end
	local list = table.clone(A.list) :: any
	for i = #list, 1, -1 do local l = list[i]; if string.find(l[1], "^Bamboo") and l[3] < -17 and Rules.edge(Path, l[2], l[3]) < 0.4 then table.remove(list, i) end end -- 広場の竹が、手前の空き地にかからないように
	for _, n in House.set do table.insert(list, { n, Room.x, Room.y, 0, Room.yaw, 0, 1 }) end
	for _, l in Path.list do table.insert(list, l) end
	for _, l in require(Shared.Trace).put do table.insert(list, l) end
	return { mesh = Set.mesh({ House }), list = list, sets = {} }
end
-- 並べる。each: 一つ置くごとに呼ぶ。skip: 置かない物
function Set.lay(parent: Instance, kit: (string) -> any, q: any, skip: ((any) -> boolean)?, each: ((any, CFrame) -> ())?)
	for _, l in q.list do
		if l[1] == "Bell" or skip and skip(l) then continue end -- 鐘は動くので、各自の画面が置く
		-- 前後は Roblox が読み込む時に合わせている（部品の Position が (-x, z, y) と一致する）。ここで回すと裏返しになる
		local cf = CFrame.new(at(l[2], l[3], l[4])) * CFrame.Angles(0, math.rad(l[5]), 0) * CFrame.Angles(-math.rad(l[6]), 0, 0)
		for _, n in q.sets[l[1]] or { l[1], (PAIR :: any)[l[1]] } do
			local src, b = kit(n), q.mesh[n]
			if src then
				local p = src:Clone()
				p.Name = n
				p.Size = Vector3.new(b[5], b[7], b[6]) * M * l[7]
				p.CFrame = cf * CFrame.new(at(b[2], b[3], b[4]) * l[7])
				p.Parent = parent
			end
		end
		if each then each(l, cf) end
	end
end
-- 章の空気。{ 霧, 色, 影の色, 時刻, 明るさ, 部屋の光, 外の光 }
Set.air = {
	{ 0.52, Color3.fromRGB(158, 172, 170), Color3.fromRGB(92, 104, 104), 17.15, 1.35, Color3.fromRGB(51, 59, 61), Color3.fromRGB(87, 99, 102) },
	{ 0.50, Color3.fromRGB(150, 160, 162), Color3.fromRGB(78, 88, 94), 17.3, 1.15, Color3.fromRGB(46, 52, 56), Color3.fromRGB(80, 90, 96) }, -- 杉の、冷たい霧
	{ 0.54, Color3.fromRGB(132, 148, 144), Color3.fromRGB(66, 82, 82), 17.6, 0.85, Color3.fromRGB(38, 48, 48), Color3.fromRGB(64, 80, 80) }, -- 水から立つ、青く淀んだ靄
	{ 0.47, Color3.fromRGB(168, 172, 170), Color3.fromRGB(96, 100, 104), 17.35, 1.2, Color3.fromRGB(56, 60, 64), Color3.fromRGB(84, 92, 98) }, -- 谷を渡る、糸のように白い霧
	{ 0.20, Color3.fromRGB(58, 48, 62), Color3.fromRGB(46, 28, 30), 23.6, 0.9, Color3.fromRGB(50, 40, 44), Color3.fromRGB(56, 52, 70) }, -- 霧の無い夜。朱の灯りと、雪
	{ 0.44, Color3.fromRGB(52, 58, 62), Color3.fromRGB(26, 30, 34), 0.2, 0.55, Color3.fromRGB(34, 36, 39), Color3.fromRGB(46, 54, 62) }, -- 灯りの届く所しか見えない、裏の里
	{ 0.50, Color3.fromRGB(136, 149, 158), Color3.fromRGB(72, 85, 96), 17.7, 1.1, Color3.fromRGB(46, 54, 60), Color3.fromRGB(78, 90, 100) }, -- 沖から寄せる、灰青い夕霧
	{ 0.52, Color3.fromRGB(122, 130, 136), Color3.fromRGB(58, 66, 74), 18.4, 0.7, Color3.fromRGB(38, 42, 47), Color3.fromRGB(58, 66, 76) }, -- 谷あいの宿。白い湯気と、夜の霧
} :: { any }
Set.air[20] = { 0.30, Color3.fromRGB(92, 108, 140), Color3.fromRGB(34, 42, 66), 4.6, 1.5, Color3.fromRGB(52, 60, 82), Color3.fromRGB(88, 102, 138) } -- 夜明け前の、澄んだ雪の山。明けていく所は、各自の画面が動かす
Set.air[21] = { 0.52, Color3.fromRGB(150, 146, 138), Color3.fromRGB(84, 82, 82), 17.5, 0.9, Color3.fromRGB(50, 50, 52), Color3.fromRGB(80, 82, 86) } -- 秋の夕方。町の見えない、薄く黄ばんだ霧
Set.air[22] = { 0.34, Color3.fromRGB(104, 122, 146), Color3.fromRGB(58, 68, 86), 21.5, 1.7, Color3.fromRGB(92, 96, 108), Color3.fromRGB(122, 134, 162) } -- 宿直室のある、夜の校舎。月明かり。ホームなので、里と同じくらいよく見えるように
Set.air[23] = { 0.30, Color3.fromRGB(96, 112, 138), Color3.fromRGB(50, 60, 80), 22.5, 1.4, Color3.fromRGB(78, 84, 98), Color3.fromRGB(108, 120, 148) } -- 夜の校舎と、霧の上の屋上。月明かり
Set.air[24] = { 0.34, Color3.fromRGB(92, 110, 134), Color3.fromRGB(48, 58, 76), 22.5, 1.3, Color3.fromRGB(74, 82, 96), Color3.fromRGB(100, 114, 140) } -- 霧に沈む渡り廊下と、夜の音楽室
Set.air[30] = { 0.42, Color3.fromRGB(162, 176, 180), Color3.fromRGB(98, 110, 116), 17.2, 1.75, Color3.fromRGB(96, 102, 108), Color3.fromRGB(138, 148, 156) } -- 夕方の霧。初めての人が迷わないよう、里と同じくらい明るく
Set.air[40] = { 0.16, Color3.fromRGB(74, 60, 48), Color3.fromRGB(40, 28, 22), 23.4, 1.0, Color3.fromRGB(92, 78, 66), Color3.fromRGB(84, 76, 78) } -- 塔の中。灯りだけの夜
function Set.sky(air: any, sky: any, n: number)
	local q = Set.air[n]
	air.Density, air.Offset, air.Color, air.Decay, air.Glare, air.Haze = q[1], 0, q[2], q[3], 0, 3.2
	sky.ClockTime, sky.Brightness, sky.Ambient, sky.OutdoorAmbient = q[4], q[5], q[6], q[7]
end
return Set

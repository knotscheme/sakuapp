--!strict
-- 銭：妖怪を祓う・頼みを果たす・余った素材を売ると増える。足りない普通の素材と、太刀筋の色に使う。人へは渡せず、ロバックスでも売らない。刀と、主の素材は売らない
local Forge, Stage = require(script.Parent:WaitForChild("Forge")) :: any, require(script.Parent:WaitForChild("Stage")) :: any
local Z = { small = 4, big = 30, boss = 80, irai = 40, bonus = 80, daily = 5 }
-- 素材の出どころ。主だけが落とす物は、売り買いできない
local BOSS: { [string]: boolean } = { shishi = true, tenko = true, dankazoe = true, yopiano = true }
for _, k in Stage.boss do BOSS[k] = true end
local rank: { [string]: number } = {} -- 1: 小さい妖怪 2: 大物
local home: { [string]: number } = {} -- 初めて手に入る章
for n, foes in Stage.foes do
	if n > 20 then continue end
	for _, k in foes do
		for id, c in Forge.drops[k] or {} do
			local r = BOSS[k] and 3 or c >= 2 and #foes > 2 and foes[#foes - 1] == k and 2 or 1
			rank[id] = math.min(rank[id] or 9, r); home[id] = math.min(home[id] or 99, n)
		end
	end
end
Z.home = home
function Z.sell(id: string): number? return id == "tama" and 5 or ({ 3, 6 })[rank[id] or 3] end -- 主の素材は、銭丸が買い取らない（nil）
function Z.buy(id: string): number? -- 店に並ばない物は nil
	if id == "tama" then return 40 end
	return ({ 20, 45 })[rank[id] or 3]
end
-- その日の棚：玉鋼と、終えた章までの素材から五つ。一日に、一つの品は五つまで
function Z.shelf(day: number, done: number): { string }
	local t = {}
	for _, id in Forge.itemOrder do if id ~= "tama" and Z.buy(id) and home[id] and home[id] <= math.max(1, done) then table.insert(t, id) end end
	local o = { "tama" }
	local h = day * 7919 % 10007
	for _ = 1, math.min(5, #t) do h = (h * h + 131) % 10007; table.insert(o, table.remove(t, h % #t + 1) :: string) end
	return o
end
-- 祓った時の銭。lv: 難しさの実りの倍率
function Z.kill(kind: string, big: boolean, gift: number): number return math.floor((BOSS[kind] and Z.boss or big and Z.big or Z.small) * gift + 0.5) end
-- 太刀筋の色：見た目だけ。"" は、刀ごとの元の色
Z.color = {
	{ id = "yuki", name = "雪", cost = 300, c = Color3.fromRGB(236, 244, 255), hot = Color3.fromRGB(190, 220, 255) },
	{ id = "waka", name = "若葉", cost = 300, c = Color3.fromRGB(178, 226, 140), hot = Color3.fromRGB(120, 210, 110) },
	{ id = "asagi", name = "浅い海", cost = 500, c = Color3.fromRGB(120, 214, 222), hot = Color3.fromRGB(60, 180, 214) },
	{ id = "fuji", name = "すみれ", cost = 500, c = Color3.fromRGB(196, 168, 240), hot = Color3.fromRGB(150, 110, 230) },
	{ id = "sakura", name = "花", cost = 800, c = Color3.fromRGB(255, 190, 210), hot = Color3.fromRGB(255, 130, 170) },
	{ id = "beni", name = "赤", cost = 800, c = Color3.fromRGB(255, 120, 96), hot = Color3.fromRGB(230, 50, 40) },
	{ id = "kin", name = "金", cost = 1500, c = Color3.fromRGB(255, 218, 130), hot = Color3.fromRGB(255, 176, 60) },
	-- 手合わせの段でもらえる色。買えない。一度もらえば、月が替わっても残る
	{ id = "tsuki", name = "月", cost = 0, dan = 3, c = Color3.fromRGB(226, 230, 255), hot = Color3.fromRGB(150, 160, 255) },
	{ id = "yoru", name = "夜", cost = 0, dan = 7, c = Color3.fromRGB(150, 120, 255), hot = Color3.fromRGB(70, 40, 190) },
} :: { any }
function Z.dye(id: any): any for _, q in Z.color do if q.id == id then return q end end return nil end
return Z

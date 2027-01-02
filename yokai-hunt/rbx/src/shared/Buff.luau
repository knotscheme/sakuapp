--!strict
-- 奥義の恵み（バフ）：奥義を放つと、自分と仲間の全員に、しばらく効く。刀ごとに中身が違う
-- 終わる時刻はサーバーが決めて "Buffs" に書く（id:時刻,…）。能力への足し方は Forge.of の一か所だけ
local B = {}
B.sec = 30
B.max = 3 -- 一人に同時に効く数。刀が持つのは、四章までの刀は二つまで、五章からの刀・課金の刀・催しの刀は三つ
-- icon: 絵（ui/buffs.png、横5・縦5）の並び。1〜15 は使い回し、16 からは課金の刀だけの絵。課金の刀は、効き目も一段高い
-- atk 攻撃 / post 崩し / gain 奥義の気 / speed 太刀の速さ / foot 足の速さ / guard 受ける傷 / regen 毎秒の回復 / wide 見切れる間 / crit 会心の率 / steady ひるまない / fire 斬るたびに噴く炎（その太刀の何割） / full その場で全回復
B.of = {
	atk = { name = "攻撃アップ", icon = 1, short = "攻撃力 +15%", say = "攻撃力が 15% 上がる", atk = 1.15 },
	guard = { name = "防御アップ", icon = 2, short = "受けるダメージ -20%", say = "受けるダメージが 20% 減る", guard = 0.8 },
	heal = { name = "回復", icon = 3, short = "体力が毎秒もどる", say = "体力が、毎秒少しずつ戻る", regen = 1.5 },
	speed = { name = "攻撃スピード", icon = 4, short = "刀の速さ +10%", say = "刀を振る速さが 10% 上がる", speed = 1.1 },
	foot = { name = "移動スピード", icon = 5, short = "走る速さ +10%", say = "走る速さが 10% 上がる", foot = 1.1 },
	crit = { name = "会心", icon = 6, short = "ときどき 1.5倍ダメージ", say = "5回に1回ほど、ダメージが 1.5倍になる", crit = 0.2 },
	parry = { name = "見切り", icon = 7, short = "見切りやすくなる", say = "見切りが、成功しやすくなる", wide = 0.08 },
	gain = { name = "奥義チャージ", icon = 8, short = "奥義のたまり +30%", say = "奥義のゲージが 30% 早くたまる", gain = 1.3 },
	post = { name = "崩し", icon = 9, short = "敵を崩す力 +25%", say = "敵の体勢を 25% 崩しやすくなる", post = 1.25 },
	steady = { name = "ひるまない", icon = 10, short = "軽い攻撃でのけぞらない", say = "軽い攻撃を受けても、のけぞらない", steady = true },
	kyubi_atk = { name = "妖狐の牙", icon = 16, short = "攻撃力 +30%", say = "攻撃力が 30% 上がる", atk = 1.3 },
	kyubi_speed = { name = "妖狐の疾駆", icon = 17, short = "刀と走りの速さ +20%", say = "刀を振る速さと走る速さが 20% 上がる", speed = 1.2, foot = 1.2 },
	kyubi_heal = { name = "妖狐の癒やし", icon = 18, short = "全回復＋持続回復", say = "体力が全回復し、そのあとも少しずつ戻る", full = true, regen = 2 },
	guren_atk = { name = "鬼の剛腕", icon = 19, short = "攻撃力 +30%", say = "攻撃力が 30% 上がる", atk = 1.3 },
	guren_guard = { name = "鬼の胸当て", icon = 20, short = "受けるダメージ -35%", say = "受けるダメージが 35% 減る", guard = 0.65 },
	guren_fire = { name = "炎の追い打ち", icon = 21, short = "斬ると炎が追加で噴く", say = "斬った所から炎が噴き上がり、追加でダメージを与える", fire = 0.4 },
} :: { [string]: any }
B.fireWait = 0.45 -- 炎が次に噴くまでの秒
B.blade = {
	mumei = { "atk" }, shiranagashi = { "foot" }, uemura = { "heal" }, honeshigure = { "post" }, tsujikaze = { "speed" }, yakusoku = { "atk", "steady" },
	nureba = { "speed", "crit" }, yamaoroshi = { "guard", "post" }, mizukagami = { "guard", "heal" }, yonaki = { "gain", "crit" }, hataori = { "parry", "speed" },
	kyubi = { "kyubi_atk", "kyubi_speed", "kyubi_heal" },
	guren = { "guren_atk", "guren_guard", "guren_fire" },
	hyoka = { "crit", "gain", "guard" },
	yatsuka = { "post", "steady" },
	wadachi = { "foot", "atk", "speed" },
	shirasawari = { "speed", "parry", "gain" },
	muen = { "atk", "post", "steady" },
	kaeribi = { "guard", "gain", "steady" },
	kumoi = { "atk", "crit", "speed" },
	yugane = { "post", "parry", "gain" },
	jusanya = { "crit", "post", "speed" },
	kaminari = { "crit", "speed", "atk" }, naraku = { "post", "guard", "steady" }, namidaame = { "gain", "crit", "speed" }, ieji = { "atk", "heal", "guard" },
	meigen = { "crit", "gain", "speed" },
	mukaebi = { "speed", "crit", "gain" },
	pc = { "gain", "speed", "crit" },
	yuibi = { "heal", "guard" },
	hatsuhi = { "atk", "crit", "heal" },
} :: { [string]: { string } }
function B.pic(id: string): (number, number) local i = B.of[id].icon - 1; return i % 5 * 192, i // 5 * 192 end
local kept: { [string]: { { id: string, at: number } } } = {}
local n = 0
local function read(s: string): { { id: string, at: number } }
	local l = kept[s]
	if l then return l end
	n += 1
	if n > 60 then table.clear(kept); n = 1 end
	l = {}
	for id, at in string.gmatch(s, "([%w_]+):([%d%.]+)") do if B.of[id] then table.insert(l :: any, { id = id, at = tonumber(at) or 0 }) end end
	kept[s] = l :: any
	return l :: any
end
-- いま効いている物。at: 終わる時刻
function B.live(p: Player): { { id: string, at: number } }
	local s = p:GetAttribute("Buffs") :: string?
	if not s or s == "" then return {} end
	local now, l = workspace:GetServerTimeNow(), {}
	for _, v in read(s) do if v.at > now then table.insert(l, v) end end
	return l
end
-- サーバー：刀 blade の恵みを足す。同じ物は、時間だけ延びる
function B.give(p: Player, blade: string)
	local l: { { id: string, at: number } } = {}
	local new = B.blade[blade] or B.blade.mumei
	for _, v in B.live(p) do if not table.find(new, v.id) then table.insert(l, v) end end
	for _, id in new do table.insert(l, { id = id, at = workspace:GetServerTimeNow() + B.sec }) end
	-- あふれたら、課金の刀の物を先に、次に長く残る物を残す
	table.sort(l, function(a, b)
		local x, y = B.of[a.id].icon > 15, B.of[b.id].icon > 15
		if x ~= y then return x end
		if a.at ~= b.at then return a.at > b.at end
		return B.of[a.id].icon < B.of[b.id].icon
	end)
	while #l > B.max do table.remove(l) end
	local t = {}
	for _, v in l do table.insert(t, string.format("%s:%.2f", v.id, v.at)) end
	p:SetAttribute("Buffs", table.concat(t, ","))
end
-- 同じ能力を上げる物が重なったら、いちばん高い物だけが効く
function B.sum(p: Player): any
	local l = B.live(p)
	if #l == 0 then return nil end
	local o: any = { atk = 1, post = 1, gain = 1, speed = 1, foot = 1, guard = 1, regen = 0, wide = 0, crit = 0, fire = 0, steady = false }
	for _, v in l do
		local d = B.of[v.id]
		for _, k in { "atk", "post", "gain", "speed", "foot", "regen", "wide", "crit", "fire" } do if d[k] then o[k] = math.max(o[k], d[k]) end end
		if d.guard then o.guard = math.min(o.guard, d.guard) end
		if d.steady then o.steady = true end
	end
	return o
end
-- 刀の説明に添える一行
function B.line(blade: string): string
	local t = {}
	for _, id in B.blade[blade] or {} do table.insert(t, B.of[id].name) end
	return table.concat(t, "・")
end
return B

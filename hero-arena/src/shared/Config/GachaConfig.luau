--!strict
-- ガチャ「ミュータント・ラボ」。コインだけで ひける（Robux では 売らない）。
-- 確率は ここの Weight（合計 1000 = 100%）で きまり、画面にも そのまま 出す。
local GachaConfig = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

GachaConfig.Cost = { One = 100, Ten = 900, FirstTen = 450 }
GachaConfig.Pity = 80 -- ★5 が 出ないまま この回数で、すきな ★5 を えらべる
GachaConfig.ResetHourJST = 0 -- 無料ガチャは 日本時間の 0時に もどる
GachaConfig.HistoryMax = 30

-- レア度：色・名前・ダブりの もどり
GachaConfig.Rarity = {
	[2] = { Name = "ノーマル", Color = rgb(90, 160, 255), Refund = 10 },
	[3] = { Name = "レア", Color = rgb(70, 220, 110), Refund = 30 },
	[4] = { Name = "エピック", Color = rgb(190, 90, 255), Refund = 100 },
	[5] = { Name = "レジェンド", Color = rgb(255, 200, 40), Refund = 0 },
}

-- Kind: job / aura / ko / back / hit / trail / hat / title / coins / badge
export type Item = { Id: string, Name: string, Kind: string, Rarity: number, Weight: number, Ref: string?, Amount: number?, Desc: string, Icon: string? }

GachaConfig.Items = {
	-- ★5（合計 3%）
	{ Id = "j_galaxy", Name = "ギャラクシー", Kind = "job", Ref = "galaxy", Rarity = 5, Weight = 10, Desc = "宇宙の変異。わく星をあやつる目玉キャラ", Icon = "galaxy" },
	{ Id = "j_shadow", Name = "シャドウ", Kind = "job", Ref = "shadow", Rarity = 5, Weight = 20, Desc = "影の変異。分身といっしょに攻める", Icon = "shadow" },
	-- ★4（合計 12%）
	{ Id = "a_galaxy", Name = "ギャラクシー オーラ", Kind = "aura", Ref = "galaxy", Rarity = 4, Weight = 20, Desc = "星くずが回るガチャ限定オーラ", Icon = "aura" },
	{ Id = "a_shadow", Name = "シャドウ フレイム", Kind = "aura", Ref = "shadow", Rarity = 4, Weight = 20, Desc = "黒い炎がゆらめくガチャ限定オーラ", Icon = "aura" },
	{ Id = "k_fireworks", Name = "KO花火", Kind = "ko", Ref = "fireworks", Rarity = 4, Weight = 20, Desc = "KOすると大きな花火が上がる", Icon = "ko" },
	{ Id = "k_meteor", Name = "KO メテオ", Kind = "ko", Ref = "meteor", Rarity = 4, Weight = 20, Desc = "KOするといん石が落ちてくる", Icon = "ko" },
	{ Id = "k_thunder", Name = "KO サンダー", Kind = "ko", Ref = "thunder", Rarity = 4, Weight = 10, Desc = "KOすると大きな雷が落ちる", Icon = "ko" },
	{ Id = "b_wings", Name = "メカ ウイング", Kind = "back", Ref = "wings", Rarity = 4, Weight = 10, Desc = "背中に光るメカの羽", Icon = "aura" },
	{ Id = "b_cape", Name = "ヒーロー マント", Kind = "back", Ref = "cape", Rarity = 4, Weight = 10, Desc = "背中に赤いマント", Icon = "aura" },
	{ Id = "b_jet", Name = "ジェット パック", Kind = "back", Ref = "jet", Rarity = 4, Weight = 10, Desc = "背中から炎がふき出す", Icon = "aura" },
	-- ★3（合計 30%）
	{ Id = "h_star", Name = "スター ヒット", Kind = "hit", Ref = "star", Rarity = 3, Weight = 50, Desc = "当てると星が飛びちる", Icon = "star" },
	{ Id = "h_heart", Name = "ハート ヒット", Kind = "hit", Ref = "heart", Rarity = 3, Weight = 50, Desc = "当てるとハートが飛びちる", Icon = "star" },
	{ Id = "h_sakura", Name = "さくらヒット", Kind = "hit", Ref = "sakura", Rarity = 3, Weight = 50, Desc = "当てると さくらが舞う", Icon = "star" },
	{ Id = "t_rainbow", Name = "にじの軌跡", Kind = "trail", Ref = "rainbow", Rarity = 3, Weight = 40, Desc = "動くと にじが残る", Icon = "star2" },
	{ Id = "c_helmet", Name = "ミュータント ヘルメット", Kind = "hat", Ref = "helmet", Rarity = 3, Weight = 40, Desc = "トゲトゲのヘルメット", Icon = "goggles" },
	{ Id = "c_mask", Name = "ヒーロー マスク", Kind = "hat", Ref = "mask", Rarity = 3, Weight = 40, Desc = "目もとをかくすマスク", Icon = "goggles" },
	{ Id = "n_ace", Name = "称号「エース」", Kind = "title", Ref = "エース", Rarity = 3, Weight = 10, Desc = "名前の上に称号が出る", Icon = "medal" },
	{ Id = "n_king", Name = "称号「ラボの王」", Kind = "title", Ref = "ラボの王", Rarity = 3, Weight = 10, Desc = "名前の上に称号が出る", Icon = "medal" },
	{ Id = "n_lucky", Name = "称号「ラッキー」", Kind = "title", Ref = "ラッキー", Rarity = 3, Weight = 10, Desc = "名前の上に称号が出る", Icon = "medal" },
	-- ★2（合計 55%）
	{ Id = "m_20", Name = "コイン 20", Kind = "coins", Amount = 20, Rarity = 2, Weight = 250, Desc = "コインがもらえる", Icon = "coins" },
	{ Id = "m_40", Name = "コイン 40", Kind = "coins", Amount = 40, Rarity = 2, Weight = 180, Desc = "コインがもらえる", Icon = "coins" },
	{ Id = "m_100", Name = "コイン 100", Kind = "coins", Amount = 100, Rarity = 2, Weight = 70, Desc = "コインがもらえる", Icon = "coins" },
	{ Id = "g_badge", Name = "ラボ バッジ", Kind = "badge", Ref = "lab", Rarity = 2, Weight = 50, Desc = "名前の横にバッジがつく", Icon = "flag" },
} :: { Item }

-- ピックアップ（画面の 大きな 絵）
GachaConfig.Pickup = { "j_galaxy", "j_shadow" }

-- そうびの わく
GachaConfig.Slots = { "back", "hat", "hit", "ko", "trail", "title", "badge" }
GachaConfig.SlotName = { back = "背中", hat = "頭", hit = "ヒット", ko = "KO演出", trail = "軌跡", title = "称号", badge = "バッジ" }

local byId: { [string]: Item } = {}
local total = 0
for _, it in GachaConfig.Items do
	byId[it.Id] = it
	total += it.Weight
end
GachaConfig.Total = total -- 1000

function GachaConfig.get(id: any): Item?
	if typeof(id) ~= "string" then
		return nil
	end
	return byId[id]
end

-- 表示用：パーセント（小数1けた）
function GachaConfig.pct(it: Item): number
	return math.floor(it.Weight / total * 1000 + 0.5) / 10
end

function GachaConfig.rarityPct(r: number): number
	local w = 0
	for _, it in GachaConfig.Items do
		if it.Rarity == r then
			w += it.Weight
		end
	end
	return math.floor(w / total * 1000 + 0.5) / 10
end

-- 1回 ひく。minRarity … それ以上だけから えらぶ（10連の ほしょう）
function GachaConfig.roll(rng: Random, minRarity: number?): Item
	local lo = minRarity or 0
	local sum = 0
	for _, it in GachaConfig.Items do
		if it.Rarity >= lo then
			sum += it.Weight
		end
	end
	local x = rng:NextNumber() * sum
	local last = GachaConfig.Items[#GachaConfig.Items]
	for _, it in GachaConfig.Items do
		if it.Rarity >= lo then
			last = it
			x -= it.Weight
			if x < 0 then
				return it
			end
		end
	end
	return last
end

-- 今日の 番号（日本時間で 日が かわる）
function GachaConfig.day(t: number): number
	return math.floor((t + (9 - GachaConfig.ResetHourJST) * 3600) / 86400)
end

-- そうび できる しゅるいか
function GachaConfig.isGear(kind: string): boolean
	return GachaConfig.SlotName[kind] ~= nil
end

return GachaConfig

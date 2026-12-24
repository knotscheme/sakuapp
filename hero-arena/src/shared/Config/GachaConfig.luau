--!strict
-- ガチャ 2しゅるい（ミュータント・ラボ／時と鬼の門）。コインだけで ひける（Robux では 売らない）。
-- 確率は ここの Weight（ガチャごとに 合計 1000 = 100%）で きまり、画面にも そのまま 出す。
-- 天井と 初回半額は ガチャごと。無料は 1日1回（どちらか 1つ）。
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

-- Kind: job / aura / num（％の数字）/ ko / back / hit / trail / hat / title / coins / badge
export type Item = { Id: string, Name: string, Kind: string, Rarity: number, Weight: number, Ref: string?, Amount: number?, Desc: string, Icon: string?, Banner: string?, Price: number? }
export type Banner = { Id: string, Name: string, Tab: string, Title: string, Color: Color3, Items: { Item }, Pickup: { string } }

local LAB = {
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

local RIFT = {
	-- ★5（合計 3%）
	{ Id = "j_chrono", Name = "クロノ", Kind = "job", Ref = "chrono", Rarity = 5, Weight = 15, Desc = "時の変異。相手の時間をおそくする時計の剣士", Icon = "chrono" },
	{ Id = "j_oni", Name = "オニ", Kind = "job", Ref = "oni", Rarity = 5, Weight = 15, Desc = "鬼の変異。怒るほど強くなる金棒使い", Icon = "oni" },
	-- ★4（合計 12%）
	{ Id = "a_chrono", Name = "クロック オーラ", Kind = "aura", Ref = "chrono", Rarity = 4, Weight = 20, Desc = "小さな歯車が回るガチャ限定オーラ", Icon = "aura" },
	{ Id = "a_oni", Name = "鬼火オーラ", Kind = "aura", Ref = "oni", Rarity = 4, Weight = 20, Desc = "赤い鬼火が燃え上がるガチャ限定オーラ", Icon = "aura" },
	{ Id = "k_clock", Name = "KO クロック", Kind = "ko", Ref = "clock", Rarity = 4, Weight = 25, Desc = "KOすると大時計が止まってくだけ散る", Icon = "r_koclock" },
	{ Id = "k_club", Name = "KO 大金棒", Kind = "ko", Ref = "club", Rarity = 4, Weight = 25, Desc = "KOすると巨大な金棒が落ちてくる", Icon = "r_koclub" },
	{ Id = "b_gear", Name = "時の歯車", Kind = "back", Ref = "gear", Rarity = 4, Weight = 15, Desc = "背中に光る針の大歯車", Icon = "r_gear" },
	{ Id = "b_taiko", Name = "雷太鼓の輪", Kind = "back", Ref = "taiko", Rarity = 4, Weight = 15, Desc = "背中に5つの太鼓の輪", Icon = "r_taiko" },
	-- ★3（合計 30%）
	{ Id = "d_clock", Name = "ナンバー「時計」", Kind = "num", Ref = "clock", Rarity = 3, Weight = 35, Desc = "％の数字が時計ばん風になる", Icon = "r_num" },
	{ Id = "d_brush", Name = "ナンバー「筆」", Kind = "num", Ref = "brush", Rarity = 3, Weight = 35, Desc = "％の数字が筆文字になる", Icon = "r_num" },
	{ Id = "d_koban", Name = "ナンバー「小判」", Kind = "num", Ref = "koban", Rarity = 3, Weight = 35, Desc = "％の数字が小判の金色になる", Icon = "r_num" },
	{ Id = "h_gear", Name = "ギア ヒット", Kind = "hit", Ref = "gear", Rarity = 3, Weight = 45, Desc = "当てると歯車が飛びちる", Icon = "r_hitgear" },
	{ Id = "h_taiko", Name = "太鼓ヒット", Kind = "hit", Ref = "taiko", Rarity = 3, Weight = 45, Desc = "当てると太鼓がひびく", Icon = "r_hittaiko" },
	{ Id = "t_clock", Name = "時の軌跡", Kind = "trail", Ref = "clock", Rarity = 3, Weight = 35, Desc = "動くと青い時間の線が残る", Icon = "r_trailclock" },
	{ Id = "t_oni", Name = "鬼火の軌跡", Kind = "trail", Ref = "oni", Rarity = 3, Weight = 35, Desc = "動くと赤い鬼火の線が残る", Icon = "r_trailoni" },
	{ Id = "c_horns", Name = "鬼の角", Kind = "hat", Ref = "horns", Rarity = 3, Weight = 25, Desc = "金のひたいあてに黒い角", Icon = "r_horns" },
	{ Id = "n_time", Name = "称号「時の旅人」", Kind = "title", Ref = "時の旅人", Rarity = 3, Weight = 5, Desc = "名前の上に称号が出る", Icon = "medal" },
	{ Id = "n_oni", Name = "称号「鬼大将」", Kind = "title", Ref = "鬼大将", Rarity = 3, Weight = 5, Desc = "名前の上に称号が出る", Icon = "r_title" },
	-- ★2（合計 55%）
	{ Id = "r_20", Name = "コイン 20", Kind = "coins", Amount = 20, Rarity = 2, Weight = 250, Desc = "コインがもらえる", Icon = "coins" },
	{ Id = "r_40", Name = "コイン 40", Kind = "coins", Amount = 40, Rarity = 2, Weight = 180, Desc = "コインがもらえる", Icon = "coins" },
	{ Id = "r_100", Name = "コイン 100", Kind = "coins", Amount = 100, Rarity = 2, Weight = 70, Desc = "コインがもらえる", Icon = "coins" },
	{ Id = "g_rift", Name = "門の バッジ", Kind = "badge", Ref = "rift", Rarity = 2, Weight = 50, Desc = "名前の横に水色のバッジがつく", Icon = "flag" },
} :: { Item }

-- Pickup … 画面の 大きな 絵・天井で えらべる ★5
GachaConfig.Banners = {
	{ Id = "lab", Name = "ミュータント・ラボ", Tab = "ミュータント\nラボ", Title = "MUTANT LAB", Color = rgb(120, 255, 110), Items = LAB, Pickup = { "j_galaxy", "j_shadow" } },
	{ Id = "rift", Name = "時と鬼の門", Tab = "時と鬼\nの門", Title = "TIME & ONI", Color = rgb(90, 225, 255), Items = RIFT, Pickup = { "j_chrono", "j_oni" } },
} :: { Banner }
-- ぜんぶの ★5（ロビーの ポッドの 見本）
GachaConfig.Pickup = {} :: { string }

-- シーズンパスの ごほうび（ガチャからは 出ない）
GachaConfig.Pass = {
	{ Id = "p_ko", Name = "KO 月断ち", Kind = "ko", Ref = "moon", Rarity = 5, Weight = 0, Desc = "KOすると満月が真っ二つに割れる", Icon = "ps_ko" },
	{ Id = "p_back", Name = "月輪の双刀", Kind = "back", Ref = "moon", Rarity = 5, Weight = 0, Desc = "背中に交差した双刀と三日月の輪", Icon = "ps_back" },
	{ Id = "p_aura", Name = "月光オーラ", Kind = "aura", Ref = "moon", Rarity = 4, Weight = 0, Desc = "青白い月の光が立ちのぼる", Icon = "ps_aura" },
	{ Id = "p_hat", Name = "白狐の面", Kind = "hat", Ref = "fox", Rarity = 4, Weight = 0, Desc = "頭の横にかける白い狐の面", Icon = "ps_hat" },
	{ Id = "p_trail", Name = "三日月の軌跡", Kind = "trail", Ref = "moon", Rarity = 4, Weight = 0, Desc = "動くと青白い月の光が残る", Icon = "ps_trail" },
	{ Id = "p_num", Name = "ナンバー「月影」", Kind = "num", Ref = "moon", Rarity = 4, Weight = 0, Desc = "％の数字が白と紺になる", Icon = "ps_num" },
	{ Id = "p_hit", Name = "三日月ヒット", Kind = "hit", Ref = "moon", Rarity = 4, Weight = 0, Desc = "当てると三日月が飛びちる", Icon = "ps_trail" },
	{ Id = "p_badge", Name = "月のバッジ", Kind = "badge", Ref = "moon", Rarity = 3, Weight = 0, Desc = "名前の横に白銀のバッジがつく", Icon = "ps_icon" },
	{ Id = "p_title", Name = "称号「月影」", Kind = "title", Ref = "月影", Rarity = 3, Weight = 0, Desc = "名前の上に称号が出る", Icon = "medal" },
	{ Id = "p_title2", Name = "称号「月を断つ者」", Kind = "title", Ref = "月を断つ者", Rarity = 4, Weight = 0, Desc = "名前の上に称号が出る", Icon = "medal" },
	{ Id = "p_novice", Name = "称号「忍び見習い」", Kind = "title", Ref = "忍び見習い", Rarity = 3, Weight = 0, Desc = "名前の上に称号が出る", Icon = "medal" },
	{ Id = "p_foxeye", Name = "称号「狐の目」", Kind = "title", Ref = "狐の目", Rarity = 3, Weight = 0, Desc = "名前の上に称号が出る", Icon = "medal" },
} :: { Item }

-- はじめての道を おわらせた しるし
GachaConfig.Extra = {
	{ Id = "n_escape", Name = "称号「脱走者」", Kind = "title", Ref = "脱走者", Rarity = 3, Weight = 0, Desc = "名前の上に称号が出る", Icon = "medal" },
} :: { Item }

-- コインショップの KO演出（ガチャからは 出ない）。ShopConfig が つかう
GachaConfig.Shop = {
	{ Id = "s_confetti", Name = "KO 紙ふぶき", Kind = "ko", Ref = "confetti", Rarity = 3, Weight = 0, Price = 1000, Desc = "クラッカーが鳴って紙ふぶきが舞う", Icon = "ko_confetti" },
	{ Id = "s_coins", Name = "KO コイン噴水", Kind = "ko", Ref = "coins", Rarity = 3, Weight = 0, Price = 1500, Desc = "大きなコインがはじけて金貨がふき上がる", Icon = "ko_coins" },
	{ Id = "s_goo", Name = "KO スライム", Kind = "ko", Ref = "goo", Rarity = 3, Weight = 0, Price = 1500, Desc = "スライムがべちゃっとはじける", Icon = "ko_goo" },
	{ Id = "s_ice", Name = "KO アイス", Kind = "ko", Ref = "ice", Rarity = 4, Weight = 0, Price = 2000, Desc = "氷の結晶が咲いてくだけ散る", Icon = "ko_ice" },
	{ Id = "s_hole", Name = "KO ブラックホール", Kind = "ko", Ref = "hole", Rarity = 4, Weight = 0, Price = 2500, Desc = "光を吸いこんで大きくはじける", Icon = "ko_hole" },
	{ Id = "s_gem", Name = "KO 虹ダイヤ", Kind = "ko", Ref = "gem", Rarity = 4, Weight = 0, Price = 3000, Desc = "巨大な虹色ダイヤがくだけ散る", Icon = "ko_gem" },
} :: { Item }

-- そうびの わく
GachaConfig.Slots = { "back", "hat", "hit", "ko", "trail", "title", "badge" }
GachaConfig.SlotName = { back = "背中", hat = "頭", hit = "ヒット", ko = "KO演出", trail = "軌跡", title = "称号", badge = "バッジ" }

local byId: { [string]: Item } = {}
local bannerById: { [string]: Banner } = {}
local totals: { [string]: number } = {} -- どれも 1000
GachaConfig.Items = {} :: { Item } -- ぜんぶの ガチャの 中身（図鑑）
for _, b in GachaConfig.Banners do
	bannerById[b.Id] = b
	totals[b.Id] = 0
	for _, it in b.Items do
		it.Banner = b.Id
		byId[it.Id] = it
		totals[b.Id] += it.Weight
		table.insert(GachaConfig.Items, it)
	end
	for _, id in b.Pickup do
		table.insert(GachaConfig.Pickup, id)
	end
end
GachaConfig.Totals = totals
for _, list in { GachaConfig.Pass, GachaConfig.Extra, GachaConfig.Shop } do
	for _, it in list do
		it.Banner = "pass"
		byId[it.Id] = it
	end
end

-- ガチャの しゅるい（しらない 名前は nil。なにも なければ ラボ）
function GachaConfig.banner(id: any): Banner?
	if id == nil then
		return GachaConfig.Banners[1]
	end
	return if typeof(id) == "string" then bannerById[id] else nil
end

function GachaConfig.get(id: any): Item?
	if typeof(id) ~= "string" then
		return nil
	end
	return byId[id]
end

-- 表示用：パーセント（小数1けた）
function GachaConfig.pct(it: Item): number
	return math.floor(it.Weight / totals[it.Banner or "lab"] * 1000 + 0.5) / 10
end

function GachaConfig.rarityPct(r: number, bannerId: string?): number
	local w = 0
	local bn = bannerById[bannerId or "lab"]
	for _, it in bn.Items do
		if it.Rarity == r then
			w += it.Weight
		end
	end
	return math.floor(w / totals[bn.Id] * 1000 + 0.5) / 10
end

-- 1回 ひく。minRarity … それ以上だけから えらぶ（10連の ほしょう）
function GachaConfig.roll(rng: Random, minRarity: number?, bannerId: string?): Item
	local lo = minRarity or 0
	local sum = 0
	local items = bannerById[bannerId or "lab"].Items
	for _, it in items do
		if it.Rarity >= lo then
			sum += it.Weight
		end
	end
	local x = rng:NextNumber() * sum
	local last = items[#items]
	for _, it in items do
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

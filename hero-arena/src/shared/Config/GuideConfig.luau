--!strict
-- はじめての道：新しい 人を 1つずつ 案内する（オープニング → ストーリー1 → ガチャ → 対戦 → …）
-- p.Guide … 0:オープニング まえ  1〜7:いまの 案内  8:おわり（まえから いる 人も 8）
local GuideConfig = {}

export type Step = { Kind: string, Text: string, Coins: number?, Medals: number?, Item: string? }

GuideConfig.Done = 8
GuideConfig.Jobs = { "beast", "flame", "magnet" }
GuideConfig.Chapter = 3 -- ストーリーを ここまで すすめると レイドの 案内
GuideConfig.Title = "n_escape"

-- Kind … なにを したら つぎへ すすむか。Coins など … できた ときの ごほうび
GuideConfig.Steps = {
	{ Kind = "story1", Text = "ステージ1をクリアしよう" },
	{ Kind = "gacha", Text = "ガチャを引いてみよう" },
	{ Kind = "match", Text = "対戦でコインをかせごう", Coins = 100 },
	{ Kind = "gacha", Text = "コインでガチャを引こう" },
	{ Kind = "story3", Text = "ストーリー3をクリアしよう" },
	{ Kind = "raid", Text = "レイドで遊んでみよう", Medals = 10 },
	{ Kind = "friend", Text = "友達をさそって対戦しよう", Item = GuideConfig.Title },
} :: { Step }

local function bestStory(p: any): number
	local best = 0
	for _, n in p.Story do
		best = math.max(best, n)
	end
	return best
end

-- いまの 案内（なければ nil）
function GuideConfig.step(p: any): (Step?, number)
	local n = p and tonumber(p.Guide) or GuideConfig.Done
	return GuideConfig.Steps[n], n
end

-- できごと（kind）で すすめる。すすんだら true
function GuideConfig.advance(p: any, kind: string): boolean
	local st, n = GuideConfig.step(p)
	if not st then
		return false
	end
	local ok = st.Kind == kind
	if st.Kind == "story1" then
		ok = bestStory(p) >= 1
	elseif st.Kind == "story3" then
		ok = bestStory(p) >= GuideConfig.Chapter
	end
	if not ok then
		return false
	end
	p.Coins += st.Coins or 0
	if st.Medals and p.Raid then
		p.Raid.Medals = (p.Raid.Medals or 0) + st.Medals
	end
	if st.Item then
		p.Gacha.Owned[st.Item] = 1
		p.Gacha.Equip.title = p.Gacha.Equip.title or st.Item
	end
	p.Guide = n + 1
	if p.Guide == 2 then
		p.Gacha.FreeDay = -1 -- さいしょの ガチャは かならず むりょうで ひける
	end
	-- つぎの ストーリーの 案内を もう こえて いたら、その まま つぎへ
	local nx = GuideConfig.Steps[p.Guide]
	if nx and nx.Kind == "story3" then
		GuideConfig.advance(p, "")
	end
	return true
end

-- オープニングの あと：えらんだ キャラで はじめる
function GuideConfig.start(p: any, job: string): boolean
	if p.Guide ~= 0 or not table.find(GuideConfig.Jobs, job) or not p.OwnedJobs[job] then
		return false
	end
	p.Guide = 1
	p.GuideJob = job
	p.Tutorial = true
	return true
end

-- いま れんしゅうつきの ステージ1か
function GuideConfig.isTutor(p: any, chapter: string, stage: number, diff: number): boolean
	return p.Guide == 1 and stage == 1 and diff == 1 and table.find(GuideConfig.Jobs, chapter) ~= nil
end

return GuideConfig

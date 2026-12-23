--!strict
-- クエスト（だんだん むずかしくなる 段階つき）と 実績
-- Kind: Matches / Wins / KOs / Story（クリアした ステージ数）/ Jobs（もっている ミュータント数）
local QuestConfig = {}

export type Quest = { Id: string, Kind: string, Label: string, Goal: number, Name: string, Reward: number }

QuestConfig.Kinds = {
	{ Kind = "Matches", Icon = "match", Label = "試合に出る" },
	{ Kind = "Wins", Icon = "win", Label = "1位になる" },
	{ Kind = "KOs", Icon = "ko", Label = "KOする" },
	{ Kind = "Story", Icon = "story", Label = "ストーリーを進める" },
	{ Kind = "Jobs", Icon = "jobs", Label = "ミュータントを集める" },
}

local TIERS: { [string]: { { number } } } = {
	Matches = { { 1, 20 }, { 5, 40 }, { 15, 80 }, { 40, 150 }, { 100, 300 } },
	Wins = { { 1, 40 }, { 3, 60 }, { 10, 120 }, { 25, 220 }, { 60, 400 } },
	KOs = { { 3, 30 }, { 15, 60 }, { 50, 120 }, { 150, 250 }, { 400, 500 } },
	Story = { { 1, 30 }, { 3, 60 }, { 7, 100 }, { 14, 160 }, { 21, 300 }, { 35, 400 }, { 49, 500 }, { 77, 1000 } },
	Jobs = { { 4, 80 }, { 6, 150 }, { 9, 300 }, { 11, 500 } },
}

QuestConfig.List = {} :: { Quest }
QuestConfig.ByKind = {} :: { [string]: { Quest } }
for _, k in QuestConfig.Kinds do
	QuestConfig.ByKind[k.Kind] = {}
	for i, t in TIERS[k.Kind] do
		local q = { Id = k.Kind .. i, Kind = k.Kind, Label = k.Label, Goal = t[1], Reward = t[2], Name = ("%s ×%d"):format(k.Label, t[1]) }
		table.insert(QuestConfig.List, q)
		table.insert(QuestConfig.ByKind[k.Kind], q)
	end
end

function QuestConfig.get(id: any): Quest?
	for _, q in QuestConfig.List do
		if q.Id == id then
			return q
		end
	end
	return nil
end

-- いまの すすみ（プロフィールから 計算）
function QuestConfig.progress(p: any, kind: string): number
	if kind == "Story" then
		local n = 0
		for _, v in (p.Story or {}) do
			n += tonumber(v) or 0
		end
		return n
	elseif kind == "Jobs" then
		local n = 0
		for _, v in (p.OwnedJobs or {}) do
			if v == true then
				n += 1
			end
		end
		return n
	end
	return tonumber((p.Stats or {})[kind]) or 0
end

-- しゅるいごとに、まだ もらっていない いちばん 下の だん（いま やっている クエスト）
function QuestConfig.current(p: any): { Quest }
	local out = {}
	local got = p.Quests or {}
	for _, k in QuestConfig.Kinds do
		for _, q in QuestConfig.ByKind[k.Kind] do
			if not got[q.Id] then
				table.insert(out, q)
				break
			end
		end
	end
	return out
end

return QuestConfig

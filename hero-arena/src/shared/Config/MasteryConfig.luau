--!strict
-- キャラの 熟練度：つかうほど その タイプの レベルが 上がる（強さは かわらない）
--  コインは レベルが 上がった ときに じどうで もらう。称号と 色ちがいは つけ外し できる
local JobConfig = require(script.Parent:WaitForChild("JobConfig"))

local MasteryConfig = {}

-- その レベルに なるまでの 合計（Lv1 = 0）
MasteryConfig.Need = { 0, 60, 160, 300, 500, 760, 1080, 1460, 1900, 2400 }
MasteryConfig.Max = #MasteryConfig.Need
-- 1試合で もらえる ぶん
MasteryConfig.Play, MasteryConfig.Win, MasteryConfig.KO, MasteryConfig.KOMax = 20, 20, 5, 4
-- レベルの ごほうび
MasteryConfig.Reward = {
	[2] = { Coins = 50 },
	[3] = { Title = "%s使い" },
	[4] = { Coins = 100 },
	[5] = { Color = "silver" },
	[6] = { Pose = true, Coins = 150 }, -- 専用ポーズ：けっか画面と エモートで つかえる
	[7] = { Title = "%sの達人" },
	[8] = { Coins = 200 },
	[9] = { Coins = 300 },
	[10] = { Title = "%sマスター", Color = "gold" },
} :: { [number]: any }
MasteryConfig.Colors = { silver = { Name = "シルバーカラー", Level = 5 }, gold = { Name = "ゴールドカラー", Level = 10 } } :: { [string]: any }

function MasteryConfig.level(xp: any): number
	local n = 1
	for i, need in MasteryConfig.Need do
		if (tonumber(xp) or 0) >= need then
			n = i
		end
	end
	return n
end

-- つぎの レベルまでの すすみ（0〜1）
function MasteryConfig.ratio(xp: number): number
	local lv = MasteryConfig.level(xp)
	local a, b = MasteryConfig.Need[lv], MasteryConfig.Need[lv + 1]
	return b and math.clamp((xp - a) / (b - a), 0, 1) or 1
end

function MasteryConfig.gain(won: boolean, kos: number): number
	return MasteryConfig.Play + (won and MasteryConfig.Win or 0) + MasteryConfig.KO * math.clamp(math.floor(kos), 0, MasteryConfig.KOMax)
end

function MasteryConfig.titleOf(job: any, lv: any): string?
	local jc = JobConfig.get(job)
	local r = MasteryConfig.Reward[lv]
	return jc and r and r.Title and string.format(r.Title, jc.Name) or nil
end

-- XP … タイプ → 合計 ／ Title … つけている 称号 { Job, Lv } ／ Pose … けっか画面で 専用ポーズを する タイプ ／ Color … タイプ → "silver" | "gold"
function MasteryConfig.migrate(raw: any): any
	local s = { XP = {}, Title = nil :: any, Color = {}, Pose = {} }
	if typeof(raw) ~= "table" then
		return s
	end
	for _, j in JobConfig.List do
		local v = typeof(raw.XP) == "table" and raw.XP[j.Id]
		if typeof(v) == "number" and v == v and v > 0 then
			s.XP[j.Id] = math.floor(math.clamp(v, 0, 1e6))
		end
		local c = typeof(raw.Color) == "table" and raw.Color[j.Id]
		if MasteryConfig.canColor(s, j.Id, c) then
			s.Color[j.Id] = c
		end
		if typeof(raw.Pose) == "table" and raw.Pose[j.Id] == true and MasteryConfig.canPose(s, j.Id) then
			s.Pose[j.Id] = true
		end
	end
	local t = raw.Title
	if typeof(t) == "table" and MasteryConfig.canTitle(s, t.Job, t.Lv) then
		s.Title = { Job = t.Job, Lv = t.Lv }
	end
	return s
end

function MasteryConfig.canTitle(s: any, job: any, lv: any): boolean
	return typeof(lv) == "number" and MasteryConfig.titleOf(job, lv) ~= nil and MasteryConfig.level(s.XP[job]) >= lv
end

MasteryConfig.PoseLevel = 6
function MasteryConfig.canPose(s: any, job: any): boolean
	return JobConfig.get(job) ~= nil and MasteryConfig.level(s.XP[job]) >= MasteryConfig.PoseLevel
end

function MasteryConfig.canColor(s: any, job: any, c: any): boolean
	local d = typeof(c) == "string" and MasteryConfig.Colors[c]
	return d and JobConfig.get(job) ~= nil and MasteryConfig.level(s.XP[job]) >= d.Level or false
end

-- ふやす（サーバーだけ）。前の レベル, 今の レベル, もらった コイン
function MasteryConfig.add(p: any, job: string, n: number): (number, number, number)
	local s = p.Mastery
	local a = MasteryConfig.level(s.XP[job])
	s.XP[job] = math.min((s.XP[job] or 0) + n, MasteryConfig.Need[MasteryConfig.Max])
	local b = MasteryConfig.level(s.XP[job])
	local coins = 0
	for lv = a + 1, b do
		local r = MasteryConfig.Reward[lv]
		coins += r and r.Coins or 0
	end
	p.Coins += coins
	return a, b, coins
end

return MasteryConfig

--!strict
-- 毎日の おたのしみ：ログインボーナス（7日で 1しゅう）と、今日のミッション
--  * 日が かわるのは 日本時間の 0時（ガチャ・レイドと おなじ）
--  * すすみは「いまの 合計 − 日が かわった ときの 合計」。数える しくみを ふやさない
--  * 休んでも ログインボーナスは つづきから（うしなう ものは ない）
local GachaConfig = require(script.Parent:WaitForChild("GachaConfig"))

local MissionConfig = {}

export type Mission = { Id: string, Kind: string, Goal: number, Name: string, Reward: number }

MissionConfig.Login = { 50, 60, 80, 100, 120, 150, 400 }

local MATCH = { Id = "m_match", Kind = "Matches", Goal = 3, Name = "試合に出る", Reward = 40 }
local KO = { Id = "m_ko", Kind = "KOs", Goal = 5, Name = "KOする", Reward = 50 }
-- 3つめは 日がわり
local THIRD = {
	{ Id = "m_win", Kind = "Wins", Goal = 1, Name = "1位になる", Reward = 60 },
	{ Id = "m_farm", Kind = "Farm", Goal = 1, Name = "スライム・ラッシュで遊ぶ", Reward = 60 },
	{ Id = "m_raid", Kind = "Raid", Goal = 1, Name = "レイドボスを倒す", Reward = 60 },
}
-- ぜんぶ できたら
local ALL = { Id = "m_all", Kind = "All", Goal = 3, Name = "今日のミッションを全部達成", Reward = 100 }

local KINDS = { "Matches", "KOs", "Wins", "Farm", "Raid" }

function MissionConfig.today(day: number): { Mission }
	return { MATCH, KO, THIRD[day % #THIRD + 1], ALL }
end

function MissionConfig.total(p: any, kind: string): number
	if kind == "Farm" then
		return tonumber((p.Farm or {}).Plays) or 0
	elseif kind == "Raid" then
		return tonumber((p.Raid or {}).Clears) or 0
	end
	return tonumber((p.Stats or {})[kind]) or 0
end

-- Day＝今日、Base＝日が かわった ときの 合計、Got＝もらった、Login＝もらった 日数（ぜんぶで）、LoginDay＝さいごに もらった 日
function MissionConfig.defaultState(): any
	return { Day = 0, Base = {}, Got = {}, Login = 0, LoginDay = 0 }
end

local function int(v: any): number
	if typeof(v) ~= "number" or v ~= v then
		return 0
	end
	return math.floor(math.clamp(v, 0, 1e9))
end

function MissionConfig.migrate(raw: any): any
	local s = MissionConfig.defaultState()
	if typeof(raw) ~= "table" then
		return s
	end
	s.Day, s.Login, s.LoginDay = int(raw.Day), int(raw.Login), int(raw.LoginDay)
	for _, k in KINDS do
		s.Base[k] = int(typeof(raw.Base) == "table" and raw.Base[k] or 0)
	end
	if typeof(raw.Got) == "table" then
		for _, m in { MATCH, KO, THIRD[1], THIRD[2], THIRD[3], ALL } do
			if raw.Got[m.Id] == true then
				s.Got[m.Id] = true
			end
		end
	end
	return s
end

-- 日が かわって いたら 新しい ミッションに する。かわったら true
function MissionConfig.roll(p: any, t: number): boolean
	local day = GachaConfig.day(t)
	if p.Mission.Day == day then
		return false
	end
	p.Mission.Day = day
	p.Mission.Got = {}
	p.Mission.Base = {}
	for _, k in KINDS do
		p.Mission.Base[k] = MissionConfig.total(p, k)
	end
	return true
end

function MissionConfig.progress(p: any, m: Mission): number
	local s = p.Mission or MissionConfig.defaultState()
	if m.Kind == "All" then
		local n = 0
		for _, o in MissionConfig.today(s.Day) do
			if o.Kind ~= "All" and MissionConfig.progress(p, o) >= o.Goal then
				n += 1
			end
		end
		return n
	end
	return math.max(0, MissionConfig.total(p, m.Kind) - (tonumber((s.Base or {})[m.Kind]) or 0))
end

-- ログインボーナス：つぎに もらう 日（1〜7）と、今日 もらえるか
function MissionConfig.login(p: any): (number, boolean)
	local s = p.Mission or MissionConfig.defaultState()
	return (s.Login or 0) % #MissionConfig.Login + 1, (s.Day or 0) > 0 and s.LoginDay ~= s.Day
end

-- もらう（サーバーだけ）。id＝"login" か ミッションの Id
function MissionConfig.claim(p: any, id: any, t: number): (number?, string?)
	MissionConfig.roll(p, t)
	local s = p.Mission
	if id == "login" then
		local n, ok = MissionConfig.login(p)
		if not ok then
			return nil, "CLAIMED"
		end
		s.Login += 1
		s.LoginDay = s.Day
		p.Coins += MissionConfig.Login[n]
		return MissionConfig.Login[n], nil
	end
	for _, m in MissionConfig.today(s.Day) do
		if m.Id == id then
			if s.Got[id] then
				return nil, "CLAIMED"
			elseif MissionConfig.progress(p, m) < m.Goal then
				return nil, "NOT_DONE"
			end
			s.Got[id] = true
			p.Coins += m.Reward
			return m.Reward, nil
		end
	end
	return nil, "BAD_QUEST"
end

return MissionConfig

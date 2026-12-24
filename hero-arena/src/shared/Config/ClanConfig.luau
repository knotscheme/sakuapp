--!strict
-- チーム（なかまの あつまり）：作る・入る・週間の チーム ランキング。数字は ここだけ
local Config = script.Parent
local JobConfig = require(Config:WaitForChild("JobConfig"))
local WeekConfig = require(Config:WaitForChild("WeekConfig"))

local ClanConfig = {}
ClanConfig.Cost = 500 -- 作る コイン
ClanConfig.Max = 20
ClanConfig.NameMax = 12
ClanConfig.Games = 5 -- この 数だけ 対戦した 人が ほうびを もらえる
ClanConfig.Join = 200 -- 参加の コイン
ClanConfig.Prizes = { 100, 60, 30 } -- 1〜3位の チームの ひとりずつに ダイヤ
ClanConfig.Full = 5 -- チームが これより 少ない 週は ダイヤが 半分
ClanConfig.Top = 20
ClanConfig.Colors = { "d8402f", "e98a1c", "3f9b45", "2f7fd6", "7a4bd0", "c9a227", "3a8f9b", "5a5f78" }

local ABC = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789" -- まぎらわしい 字は なし
ClanConfig.CodeLen = 6
function ClanConfig.newCode(rng: any): string
	local out = {}
	for i = 1, ClanConfig.CodeLen do
		local k = rng:NextInteger(1, #ABC)
		out[i] = ABC:sub(k, k)
	end
	return table.concat(out)
end
function ClanConfig.code(v: any): string?
	if typeof(v) ~= "string" then
		return nil
	end
	local s = v:upper():gsub("[^%w]", "")
	return #s == ClanConfig.CodeLen and s or nil
end

-- まえと うしろの あきを とる。長すぎ・みじかすぎ・改行は nil
function ClanConfig.name(v: any): string?
	if typeof(v) ~= "string" or v:find("%c") then
		return nil
	end
	local s = v:match("^%s*(.-)%s*$") or ""
	local n = utf8.len(s)
	return n and n >= 2 and n <= ClanConfig.NameMax and s or nil
end
function ClanConfig.emblem(job: any, col: any): boolean
	return JobConfig.get(job) ~= nil and typeof(col) == "number" and ClanConfig.Colors[col] ~= nil
end

function ClanConfig.dia(place: number?, teams: number): number
	local d = place and ClanConfig.Prizes[place] or 0
	return teams >= ClanConfig.Full and d or math.floor(d / 2)
end

-- プレイヤーの きろく：Id＝いまの チーム、W＝週、Games＝この チームで たたかった 数、Prev＝まだ わたして いない 前の 週
function ClanConfig.defaultState(): any
	return { Id = "", W = 0, Games = 0 }
end
local function int(v: any, hi: number): number
	return typeof(v) == "number" and v == v and math.floor(math.clamp(v, 0, hi)) or 0
end
function ClanConfig.migrate(raw: any): any
	local s = ClanConfig.defaultState()
	if typeof(raw) ~= "table" then
		return s
	end
	s.Id = ClanConfig.code(raw.Id) or ""
	s.W, s.Games = int(raw.W, 1e6), int(raw.Games, 1e5)
	local pv = raw.Prev
	if typeof(pv) == "table" and int(pv.W, 1e6) > 0 and ClanConfig.code(pv.Id) then
		s.Prev = { W = int(pv.W, 1e6), Games = int(pv.Games, 1e5), Id = ClanConfig.code(pv.Id) }
	end
	return s
end
function ClanConfig.roll(p: any, t: number): any
	local cur = WeekConfig.id(t)
	p.Clan = p.Clan or ClanConfig.defaultState()
	local s = p.Clan
	if s.W ~= cur then
		if s.Id ~= "" and s.Games > 0 then
			s.Prev = { W = s.W, Games = s.Games, Id = s.Id }
		end
		s.W, s.Games = cur, 0
	end
	return s
end

return ClanConfig

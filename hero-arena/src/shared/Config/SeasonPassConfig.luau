--!strict
-- シーズンパス：遊ぶと パスレベルが 上がり、ごほうびが もらえる（つよさは 売らない）
--  * だれでも もらえる 段（Free）と、ダイヤで 買った人の 段（Paid＝見た目だけ）
--  * 期間は From 月〜To 月（RankConfig.seasonId と おなじ 番号）。おわっても もらった ものは なくならない
local JobConfig = require(script.Parent:WaitForChild("JobConfig"))
local EvoConfig = require(script.Parent:WaitForChild("EvoConfig"))
local GachaConfig = require(script.Parent:WaitForChild("GachaConfig"))
local RankConfig = require(script.Parent:WaitForChild("RankConfig"))

local Pass = {}

export type Reward = { Coins: number?, Item: string?, Skin: string? }
export type Season = { Id: number, From: number, To: number, Name: string, Skin: string, Free: { [number]: Reward }, Paid: { [number]: Reward } }

Pass.Price = 500 -- ダイヤ
Pass.Max = 30
Pass.Need = 100 -- 1レベルに いる ポイント
-- ポイント：試合・勝ち・KO（5回まで）・ミッション
Pass.Match, Pass.Win, Pass.KO, Pass.KOMax, Pass.Mission = 30, 20, 4, 5, 30

Pass.Seasons = {
	{
		Id = 1,
		From = 202612, -- 12月の おわりから はじめて、1月 いっぱい
		To = 202701,
		Name = "月影の忍",
		Skin = "moon",
		Free = {
			[1] = { Coins = 50 }, [2] = { Coins = 30 }, [4] = { Coins = 40 }, [5] = { Item = "p_novice" }, [6] = { Coins = 40 }, [7] = { Coins = 50 }, [9] = { Coins = 50 },
			[10] = { Coins = 100 }, [12] = { Coins = 60 }, [13] = { Coins = 60 }, [14] = { Coins = 60 }, [16] = { Coins = 70 }, [17] = { Coins = 70 }, [19] = { Coins = 80 }, [20] = { Item = "p_foxeye" },
			[21] = { Coins = 80 }, [23] = { Coins = 90 }, [24] = { Coins = 90 }, [25] = { Coins = 150 }, [27] = { Coins = 100 }, [28] = { Coins = 100 }, [29] = { Coins = 120 }, [30] = { Coins = 300 },
		},
		Paid = {
			[1] = { Skin = "moon" }, [3] = { Item = "p_title" }, [5] = { Item = "p_num" }, [8] = { Item = "p_trail" }, [11] = { Item = "p_hat" }, [13] = { Item = "p_badge" }, [15] = { Item = "p_ko" },
			[18] = { Item = "p_hit" }, [20] = { Item = "p_back" }, [23] = { Item = "p_aura" }, [27] = { Item = "p_title2" }, [30] = { Skin = "moong" },
		},
	},
} :: { Season }

function Pass.season(t: number): Season?
	local id = RankConfig.seasonId(t)
	for _, s in Pass.Seasons do
		if id >= s.From and id <= s.To then
			return s
		end
	end
	return nil
end
function Pass.byId(id: any): Season?
	for _, s in Pass.Seasons do
		if s.Id == id then
			return s
		end
	end
	return nil
end
-- おわる 時こく（To の 月の おわり）
function Pass.endsAt(s: Season, t: number): number
	local e = RankConfig.seasonEnds(t)
	while RankConfig.seasonId(e) <= s.To do
		e = RankConfig.seasonEnds(e)
	end
	return e
end

-- Season＝どの シーズンの きろくか、Xp＝ポイント、Paid＝買った、Got＝もらった（"f3" "p15"）
function Pass.defaultState(): any
	return { Season = 0, Xp = 0, Paid = false, Got = {} }
end
function Pass.migrate(raw: any): any
	local s = Pass.defaultState()
	local sn = typeof(raw) == "table" and Pass.byId(raw.Season)
	if not sn then
		return s
	end
	s.Season = sn.Id
	s.Paid = raw.Paid == true
	if typeof(raw.Xp) == "number" and raw.Xp == raw.Xp then
		s.Xp = math.floor(math.clamp(raw.Xp, 0, 1e6))
	end
	if typeof(raw.Got) == "table" then
		for i = 1, Pass.Max do
			for _, k in { "f" .. i, "p" .. i } do
				if raw.Got[k] == true then
					s.Got[k] = true
				end
			end
		end
	end
	return s
end

-- はじめから レベル1（買った しゅんかんに 1段目が もらえる）
function Pass.level(xp: any): number
	return math.min(Pass.Max, 1 + math.floor((tonumber(xp) or 0) / Pass.Need))
end
function Pass.reward(sn: Season?, lane: string, i: number): Reward?
	return sn and (if lane == "p" then sn.Paid else sn.Free)[i] or nil
end
-- いま もらえるか
function Pass.can(s: any, lane: string, i: number): boolean
	return Pass.reward(Pass.byId(s.Season), lane, i) ~= nil and i <= Pass.level(s.Xp) and not s.Got[lane .. i] and (lane == "f" or s.Paid == true)
end
function Pass.waiting(s: any): number
	local n = 0
	for i = 1, Pass.Max do
		n += (Pass.can(s, "f", i) and 1 or 0) + (Pass.can(s, "p", i) and 1 or 0)
	end
	return n
end

-- わたす（サーバーだけ）
function Pass.grant(p: any, r: Reward)
	if r.Coins then
		p.Coins += r.Coins
	elseif r.Skin then
		local sk = EvoConfig.skin(r.Skin)
		if sk and not p.Skins[sk.Id] then
			p.Skins[sk.Id] = true
			-- その タイプを もっていない 人も つかえる
			if JobConfig.get(sk.Job) then
				p.OwnedJobs[sk.Job] = true
			end
			EvoConfig.wear(p, sk.Id, true)
		end
	elseif r.Item then
		local it = GachaConfig.get(r.Item)
		if it then
			p.Gacha.Owned[it.Id] = math.max(1, p.Gacha.Owned[it.Id] or 0)
			if it.Kind == "aura" then
				p.OwnedAuras[it.Ref] = true
			elseif it.Kind == "num" then
				p.OwnedNumbers[it.Ref] = true
			end
		end
	end
end
local function take(p: any, lane: string, i: number)
	local s = p.Pass
	s.Got[lane .. i] = true
	Pass.grant(p, Pass.reward(Pass.byId(s.Season), lane, i) :: Reward)
end

-- シーズンが かわって いたら：もらい わすれを わたして から あたらしく する。かわったら true
function Pass.roll(p: any, t: number): boolean
	local sn = Pass.season(t)
	local id = sn and sn.Id or 0
	if p.Pass.Season == id then
		return false
	end
	Pass.claimAll(p)
	p.Pass = Pass.defaultState()
	p.Pass.Season = id
	return true
end
function Pass.claimAll(p: any): { any }
	local out = {}
	for i = 1, Pass.Max do
		for _, lane in { "f", "p" } do
			if Pass.can(p.Pass, lane, i) then
				take(p, lane, i)
				table.insert(out, { lane = lane, tier = i })
			end
		end
	end
	return out
end
function Pass.claim(p: any, lane: any, i: any, t: number): (boolean, string?)
	Pass.roll(p, t)
	if (lane ~= "f" and lane ~= "p") or typeof(i) ~= "number" or not Pass.reward(Pass.byId(p.Pass.Season), lane, i) then
		return false, "BAD_ITEM"
	elseif p.Pass.Got[lane .. i] then
		return false, "CLAIMED"
	elseif not Pass.can(p.Pass, lane, i) then
		return false, "NOT_YET"
	end
	take(p, lane, i)
	return true, nil
end
-- 買う：1段目の アバターは すぐ わたす
function Pass.buy(p: any, t: number): (boolean, string?)
	Pass.roll(p, t)
	if p.Pass.Season == 0 then
		return false, "BAD_ITEM"
	elseif p.Pass.Paid then
		return false, "OWNED"
	elseif p.Diamonds < Pass.Price then
		return false, "NO_DIAMONDS"
	end
	p.Diamonds -= Pass.Price
	p.Pass.Paid = true
	if Pass.can(p.Pass, "p", 1) then
		take(p, "p", 1)
	end
	return true, nil
end

function Pass.gain(won: boolean, kos: number): number
	return Pass.Match + (won and Pass.Win or 0) + math.clamp(math.floor(kos), 0, Pass.KOMax) * Pass.KO
end
-- ポイントを たす。まえと あとの レベルを かえす（パスが ない 時期は nil）
function Pass.add(p: any, n: number, t: number): (number?, number?)
	Pass.roll(p, t)
	if p.Pass.Season == 0 then
		return nil, nil
	end
	local a = Pass.level(p.Pass.Xp)
	p.Pass.Xp = math.min(p.Pass.Xp + n, (Pass.Max - 1) * Pass.Need)
	return a, Pass.level(p.Pass.Xp)
end

return Pass

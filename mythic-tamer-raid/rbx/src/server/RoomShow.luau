-- マイルームの「見せる用の写し」（オフラインの友だちも部屋を見学できるように）
-- 部屋の主がゲームにいないときは、この写しを見せる。いいねは写しの pend にためて、主が次に来たときに部屋のいいねへ足す
-- キー＝UserId。中身＝{ n＝表示名, h＝{ lv, wall, floor, bgm, it, wi }, likes＝いいねの合計, pend＝まだ部屋に足していないいいね, t＝更新した時刻 }
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local M = {}

local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("MTR_RoomShow_v1")
end)

local cache: { [number]: { v: any, t: number } } = {} -- 読んだ写し（2分おぼえる）
local friendCache: { [number]: { list: any, t: number } } = {} -- フレンド一覧（5分おぼえる）
local dirty: { [Player]: boolean } = {}

local function snap(plr: Player, h)
	return {
		n = plr.DisplayName,
		h = { lv = h.lv, wall = h.wall, floor = h.floor, bgm = h.bgm, it = h.it, wi = h.wi },
	}
end

-- 写しを書く（いいねの pend はそのまま残す）
local function write(plr: Player, h)
	if not store then
		return
	end
	local s = snap(plr, h)
	local ok, err = pcall(function()
		(store :: DataStore):UpdateAsync(tostring(plr.UserId), function(old)
			old = type(old) == "table" and old or {}
			local pend = tonumber(old.pend) or 0
			return { n = s.n, h = s.h, likes = (tonumber(h.likes) or 0) + pend, pend = pend, t = os.time() }
		end)
	end)
	if not ok then
		warn("[MTR] roomshow write", err)
	end
	cache[plr.UserId] = nil
end

-- 部屋が変わった：少しまとめてから書く（30秒に1回まで）
function M.touch(plr: Player, getHome: () -> any)
	if dirty[plr] then
		return
	end
	dirty[plr] = true
	task.delay(30, function()
		dirty[plr] = nil
		if plr.Parent then
			local h = getHome()
			if h then
				write(plr, h)
			end
		end
	end)
end

-- 出るとき：すぐ書く
function M.flush(plr: Player, h)
	dirty[plr] = nil
	if h then
		write(plr, h)
	end
end

-- 来たとき：いない間についたいいねを受け取る（足した数を返す）
function M.takePend(plr: Player): number
	if not store then
		return 0
	end
	local got = 0
	pcall(function()
		(store :: DataStore):UpdateAsync(tostring(plr.UserId), function(old)
			if type(old) ~= "table" or (tonumber(old.pend) or 0) <= 0 then
				got = 0
				return nil -- 変えない
			end
			got = tonumber(old.pend) or 0
			old.pend = 0
			return old
		end)
	end)
	return got
end

-- 写しを読む（なければ nil）
function M.get(uid: number): any
	local c = cache[uid]
	if c and os.clock() - c.t < 120 then
		return c.v
	end
	if not store then
		return nil
	end
	local ok, v = pcall(function()
		return (store :: DataStore):GetAsync(tostring(uid))
	end)
	if not ok then
		return nil
	end
	v = if type(v) == "table" and type(v.h) == "table" then v else nil
	cache[uid] = { v = v, t = os.clock() }
	return v
end

-- オフラインの部屋にいいね（写しの likes と pend を 1 ふやす）。新しい合計を返す
function M.like(uid: number): number?
	if not store then
		return nil
	end
	local total = nil
	local ok = pcall(function()
		(store :: DataStore):UpdateAsync(tostring(uid), function(old)
			if type(old) ~= "table" then
				return nil
			end
			old.likes = (tonumber(old.likes) or 0) + 1
			old.pend = (tonumber(old.pend) or 0) + 1
			total = old.likes
			return old
		end)
	end)
	if ok and total then
		local c = cache[uid]
		if c and c.v then
			c.v.likes = total
		end
	end
	return total
end

-- フレンド（UserId と表示名）。多いときは最初の 200 人まで
function M.friends(plr: Player): { { u: number, n: string } }
	local c = friendCache[plr.UserId]
	if c and os.clock() - c.t < 300 then
		return c.list
	end
	local list = {}
	pcall(function()
		local pages = Players:GetFriendsAsync(plr.UserId)
		while true do
			for _, f in pages:GetCurrentPage() do
				table.insert(list, { u = f.Id, n = f.DisplayName or f.Username })
			end
			if pages.IsFinished or #list >= 200 then
				break
			end
			pages:AdvanceToNextPageAsync()
		end
	end)
	friendCache[plr.UserId] = { list = list, t = os.clock() }
	return list
end

Players.PlayerRemoving:Connect(function(plr)
	dirty[plr] = nil
	friendCache[plr.UserId] = nil
end)

return M

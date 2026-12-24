--!strict
-- UI の 絵の 読みこみ。ロード画面で まつのは ロビーで すぐ 見える 絵（first）だけ、のこりは うしろで 読む。
-- 読むのは PreloadAsync だけ（見えない ImageLabel で もちつづけたり、読めるまで Image を 入れなおしたり すると、
-- 新しい 絵が いつまでも 出なく なった）。ダウンロードした 絵は Roblox が 端末に 保存する
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local BossConfig = require(Shared:WaitForChild("Config"):WaitForChild("BossConfig"))

local player = Players.LocalPlayer
local ArtLoad = {}

local BATCH, TRIES = 6, 4
local FIRST_LIMIT = 8 -- ロード画面が 絵を まつ 長さ（秒）。1まい こわれて いても ここで すすむ

-- たまにしか 出ない 大きな 絵（ダウンロードだけ。もちつづけない＝スマホの メモリを まもる）
local BIG = { Event = true, Story = true, Gacha = true, tut = true, tutorial = true, loading = true, op = true }

-- keep … もちつづける 絵（大事な じゅん） ／ rest … ダウンロードだけ
function ArtLoad.list(): ({ string }, { string })
	local keep: { string }, rest: { string }, seen: { [string]: boolean } = {}, {}, {}
	local function add(v: any, out: { string }, all: boolean?)
		if typeof(v) == "string" then
			if v:match("^rbxassetid://%d+$") and not seen[v] then
				seen[v] = true
				table.insert(out, v)
			end
		elseif typeof(v) == "table" then
			for k, x in v do
				if all or not BIG[k] then
					add(x, out, all)
				end
			end
		end
	end
	local A = Art :: any
	for _, g in { A.UI.part, A.Type, A.Dia, A.Icon, A.UI.ic, A.UI.btn, A.UI.card, A.UI, A } do
		add(g, keep)
	end
	for _, b in BossConfig.List do -- ストーリーの ボスの 顔
		add(b.Face, keep)
	end
	add(A, rest, true)
	return keep, rest
end

-- ダウンロードが おわった 絵なのに まだ 出て いない ところを、1回だけ 入れなおす
function ArtLoad.kick(only: { [string]: boolean }): number
	local n = 0
	local pg = player and player:FindFirstChild("PlayerGui")
	for _, d in pg and pg:GetDescendants() or {} do
		if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and only[d.Image] and not d.IsLoaded then
			local id = d.Image
			d.Image = ""
			d.Image = id
			n += 1
		end
	end
	return n
end

-- ロード画面で まつ 絵（ロビーの ボタン・コイン・タイプの 印）
function ArtLoad.first(): { [string]: boolean }
	local out: { [string]: boolean } = {}
	local function add(v: any)
		if typeof(v) == "string" then
			out[v] = true
		elseif typeof(v) == "table" then
			for _, x in v do
				add(x)
			end
		end
	end
	local U = Art.UI
	for _, g in { U.part, U.btn, Art.Icon, Art.Dia.one, Art.Banner, U.ic.avatar, U.ic.quest, U.ic.power } :: { any } do
		add(g)
	end
	return out
end

local function progress(v: number)
	player:SetAttribute("HA_Art", v)
end

-- じゅんばんに 読む（lanes … どうじに なん列か）。each … 1まとまり おわる たび。おわるまで まつ
function ArtLoad.fetch(list: { string }, lanes: number, each: ((number) -> ())?)
	local at, open, done = 1, lanes, 0
	for _ = 1, lanes do
		task.spawn(function()
			while at <= #list do
				local from = at
				at += BATCH
				local ids = table.move(list, from, math.min(from + BATCH - 1, #list), 1, {})
				local n = #ids
				for try = 1, TRIES do
					local good: { [string]: boolean }, bad: { string } = {}, {}
					local ok = pcall(function()
						ContentProvider:PreloadAsync(ids :: any, function(id: string, st: Enum.AssetFetchStatus)
							if st == Enum.AssetFetchStatus.Success then
								good[id] = true
							else
								table.insert(bad, id)
							end
						end)
					end)
					if next(good) then
						ArtLoad.kick(good)
					end
					if ok and #bad == 0 then
						break
					end
					if #bad > 0 then
						ids = bad
					end
					task.wait(try)
				end
				done += n
				if each then
					each(done)
				end
			end
			open -= 1
		end)
	end
	while open > 0 do
		task.wait(0.05)
	end
end

function ArtLoad.run()
	local keep, rest = ArtLoad.list()
	local need = ArtLoad.first()
	local now: { string }, later: { string } = {}, {}
	for _, id in keep do
		table.insert(need[id] and now or later, id)
	end
	progress(0)
	-- 1) ロード画面の あいだ：すぐ 見える 絵だけ（FIRST_LIMIT 秒で あきらめて すすむ。読みこみは つづく）
	task.delay(FIRST_LIMIT, progress, 1)
	ArtLoad.fetch(now, 4, function(done)
		if player:GetAttribute("HA_Art") ~= 1 then
			progress(done / math.max(1, #now))
		end
	end)
	progress(1)
	-- 2) あそべる ように なってから のこり、さいごに 大きな 絵
	ArtLoad.fetch(later, 3)
	ArtLoad.fetch(rest, 2)
end

return ArtLoad

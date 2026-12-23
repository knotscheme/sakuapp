--!strict
-- UI の 絵の 読みこみ。ロード画面で まつのは ロビーで すぐ 見える 絵（first）だけ。
-- のこりは ロビーに 入った あと うしろで 読む。メモリから すてられない ように 小さな 点で もちつづける
-- ダウンロードした 絵は Roblox が 端末に 自動で 保存するので、2回目からは はやい
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))

local player = Players.LocalPlayer
local ArtLoad = {}

local BATCH, LANES, TRIES = 8, 4, 3
local KICK = 10 -- 出てこない 絵を よみなおす 間かく（秒）
local FIRST_LIMIT = 8 -- ロード画面が 絵を まつ 長さ（秒）。1まい こわれて いても ここで すすむ
local LIMIT = 40 -- うしろの 読みこみを あきらめる まで

-- たまにしか 出ない 大きな 絵（ダウンロードだけ。もちつづけない＝スマホの メモリを まもる）
local BIG = { Story = true, Gacha = true, tut = true, tutorial = true, loading = true }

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
	add(A, rest, true)
	return keep, rest
end

-- まだ 出て いない 絵を もういちど よませる
function ArtLoad.kick(only: { [string]: boolean }?): number
	local n = 0
	local pg = player:FindFirstChild("PlayerGui")
	for _, d in pg and pg:GetDescendants() or {} do
		if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and d.Image ~= "" and not d.IsLoaded then
			local id = d.Image
			if (only and only[id]) or (not only and d.Visible and d.AbsoluteSize.X > 0) then
				d.Image = ""
				d.Image = id
				n += 1
			end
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

-- もちつづける ための 絵：絵の すみ 8×8 だけを 8×8 で おく（絵の ほんとうの 細かさで 読まれる）。
-- 1つずつ ほぼ とうめい。まとめて けす CanvasGroup は 機種に よって きかず、大きな 絵が 見えて しまった
local DOT = 8
function ArtLoad.hold(ids: { string }): { ImageLabel }
	local gui = Instance.new("ScreenGui")
	gui.Name = "HA_Keep"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = -100
	local out = {}
	for _, id in ids do
		local im = Instance.new("ImageLabel")
		im.BackgroundTransparency = 1
		im.BorderSizePixel = 0
		im.Active = false
		im.Size = UDim2.fromOffset(DOT, DOT)
		im.ImageRectSize = Vector2.new(DOT, DOT)
		im.ImageTransparency = 0.998 -- 1 に すると えがかれず、すてられて しまう
		im.Image = id
		im.Parent = gui
		table.insert(out, im)
	end
	gui.Parent = player:WaitForChild("PlayerGui")
	return out
end

local function progress(v: number)
	player:SetAttribute("HA_Art", v)
end

-- まだの 絵が なん枚か ／ kick … 読みなおす
local function missing(labels: { ImageLabel }, kick: boolean?): number
	local n = 0
	for _, im in labels do
		if not im.IsLoaded then
			n += 1
			if kick then
				local id = im.Image
				im.Image = ""
				im.Image = id
			end
		end
	end
	return n
end

-- たまにしか 出ない 絵：いくつかの 列に わけて ダウンロードだけ
local function download(rest: { string })
	local at = 1
	for _ = 1, LANES do
		task.spawn(function()
			while at <= #rest do
				local from = at
				at += BATCH
				local ids = table.move(rest, from, math.min(from + BATCH - 1, #rest), 1, {})
				for try = 1, TRIES do
					local bad: { [string]: boolean } = {}
					pcall(function()
						ContentProvider:PreloadAsync(ids :: any, function(id: string, st: Enum.AssetFetchStatus)
							bad[id] = st ~= Enum.AssetFetchStatus.Success or nil
						end)
					end)
					if next(bad) == nil then
						break
					end
					ids = {}
					for id in bad do
						table.insert(ids, id)
					end
					task.wait(try)
				end
			end
		end)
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
	-- 1) ロード画面の あいだ：すぐ 見える 絵だけ
	local labels = ArtLoad.hold(now)
	local t0, kicked = os.clock(), os.clock()
	while true do
		local kick = os.clock() - kicked > 3
		if kick then
			kicked = os.clock()
		end
		local n = missing(labels, kick)
		progress((#labels - n) / math.max(1, #labels))
		if n == 0 or os.clock() - t0 > FIRST_LIMIT then
			break
		end
		task.wait(0.1)
	end
	progress(1)
	-- 2) あそべる ように なってから うしろで のこり
	for _, im in ArtLoad.hold(later) do
		table.insert(labels, im)
	end
	t0 = os.clock()
	while missing(labels) > 0 and os.clock() - t0 < LIMIT do
		task.wait(KICK)
		missing(labels, true)
		ArtLoad.kick()
	end
	-- 3) さいごに 大きな 絵
	download(rest)
end

return ArtLoad

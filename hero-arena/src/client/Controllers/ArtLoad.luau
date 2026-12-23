--!strict
-- UI の 絵を ロード画面の あいだに ぜんぶ 読みこみ、メモリから すてられない ように もちつづける
-- （Roblox は 画面に 出て いない 絵を メモリから すてる。そのままだと まどを ひらく たびに あらい 絵から 読みなおしに なる）
-- ダウンロードした 絵は Roblox が 端末に 自動で 保存するので、2回目からの ロードは はやい
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))

local player = Players.LocalPlayer
local ArtLoad = {}

local BATCH, LANES, TRIES = 8, 4, 3
local KICK = 6 -- 出てこない 絵を よみなおす 間かく（秒）
local LIMIT = 90 -- ここまで 出なければ あきらめる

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

-- もちつづける ための 見えない 絵。画面に「出て いる」あつかいに するので すてられない
-- 小さく 出すと あらい 絵しか 読まれないので、つかう 大きさで おく
function ArtLoad.hold(ids: { string }): { ImageLabel }
	local gui = Instance.new("ScreenGui")
	gui.Name = "HA_Keep"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = -100
	local g = Instance.new("CanvasGroup")
	g.Size = UDim2.fromScale(1, 1)
	g.BackgroundTransparency = 1
	g.GroupTransparency = 0.998 -- 1 に すると えがかれず、すてられて しまう
	g.Interactable = false
	g.Parent = gui
	local out = {}
	for _, id in ids do
		local im = Instance.new("ImageLabel")
		im.BackgroundTransparency = 1
		im.Size = UDim2.fromOffset(320, 320)
		im.Image = id
		im.Parent = g
		table.insert(out, im)
	end
	gui.Parent = player:WaitForChild("PlayerGui")
	return out
end

local function progress(v: number)
	player:SetAttribute("HA_Art", v)
end

function ArtLoad.run()
	local keep, rest = ArtLoad.list()
	local total = #keep + #rest
	local doneRest = 0
	progress(0)
	-- のこり：いくつかの 列に わけて どうじに ダウンロード
	local at = 1
	for _ = 1, LANES do
		task.spawn(function()
			while at <= #rest do
				local from = at
				at += BATCH
				local ids = table.move(rest, from, math.min(from + BATCH - 1, #rest), 1, {})
				local n = #ids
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
				doneRest += n
			end
		end)
	end
	-- もちつづける 絵：ほんとうに 出せる ように なるまで 見はる
	local labels = ArtLoad.hold(keep)
	local t0 = os.clock()
	local kicked = t0
	while true do
		local n = 0
		for _, im in labels do
			if im.IsLoaded then
				n += 1
			end
		end
		progress(math.min(1, (n + doneRest) / math.max(1, total)))
		if (n >= #labels and doneRest >= #rest) or os.clock() - t0 > LIMIT then
			break
		end
		if os.clock() - kicked > KICK then
			kicked = os.clock()
			for _, im in labels do
				if not im.IsLoaded then
					local id = im.Image
					im.Image = ""
					im.Image = id
				end
			end
		end
		task.wait(0.2)
	end
	progress(1)
	ArtLoad.kick()
end

return ArtLoad

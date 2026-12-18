-- ロード画面（スタート・対戦・ストーリー）。ReplicatedFirst とクライアントの両方から使う
local Ids = require(script.Parent:WaitForChild("LoadIds"))

local M = {}

local TIPS = {
	"箱をこわすと、お宝のコインが出ることがある",
	"爆風は壁で止まる。箱は1つこわすと止まる",
	"ゲージがたまったら必殺技。相手をまとめて目を回そう",
	"残り30秒から夜明け。外側から壁がせまってくる",
	"キャラを強化すると、Tierが上がってHPが増える",
	"アジトで仲間を雇うと、その子のストーリーも遊べる",
	"デイリーミッションは毎日0時に新しくなる",
	"自分の爆弾の爆風にも当たるので気をつけよう",
}

local NAVY = Color3.fromRGB(27, 31, 59)
local CREAM = Color3.fromRGB(255, 241, 201)
local YEL = Color3.fromRGB(255, 210, 30)

-- kind: "start" / "vs" / "story" / "raid"
function M.make(kind: string): ScreenGui
	local g = Instance.new("ScreenGui")
	g.Name = "BC_Loading"
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.ScreenInsets = Enum.ScreenInsets.None
	g.DisplayOrder = 100
	local bg = Instance.new("Frame")
	bg.Name = "Bg"
	bg.BackgroundColor3 = NAVY
	bg.BorderSizePixel = 0
	bg.Size = UDim2.fromScale(1, 1)
	bg.Active = true
	bg.Parent = g
	local img = Instance.new("ImageLabel")
	img.Name = "Art"
	img.BackgroundTransparency = 1
	img.Image = Ids["load_" .. kind] or Ids.load_start or ""
	img.ScaleType = Enum.ScaleType.Crop
	img.Size = UDim2.fromScale(1, 1)
	img.Parent = bg
	-- 下の暗い帯
	local band = Instance.new("Frame")
	band.Name = "Band"
	band.BackgroundColor3 = Color3.new(0, 0, 0)
	band.BorderSizePixel = 0
	band.AnchorPoint = Vector2.new(0, 1)
	band.Position = UDim2.fromScale(0, 1)
	band.Size = UDim2.fromScale(1, 0.24)
	band.Parent = bg
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 0.35), NumberSequenceKeypoint.new(1, 0.2) })
	grad.Parent = band
	local function text(name: string, size: number, col: Color3, y: number): TextLabel
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.AnchorPoint = Vector2.new(0.5, 1)
		l.Position = UDim2.new(0.5, 0, 1, y)
		l.Size = UDim2.new(0.9, 0, 0, size + 8)
		l.Font = Enum.Font.GothamBlack
		l.TextSize = size
		l.TextColor3 = col
		l.TextStrokeColor3 = NAVY
		l.TextStrokeTransparency = 0.2
		l.Text = ""
		l.Parent = bg
		return l
	end
	local tip = text("Tip", 16, CREAM, -14)
	tip.Text = "ヒント：" .. TIPS[math.random(1, #TIPS)]
	local load = text("Load", 22, YEL, -44)
	load.Text = if kind == "vs" then "対戦の準備中" elseif kind == "story" then "現場へ移動中" elseif kind == "raid" then "レイドへ移動中" else "読み込み中"
	-- 点を動かす
	task.spawn(function()
		local base = load.Text
		local n, placed = 0, false
		for _ = 1, 600 do -- 最大4分
			if g.Parent then
				placed = true
			elseif placed then
				break -- 消された
			end
			n = n % 3 + 1
			local pct = load:GetAttribute("Pct")
			load.Text = base .. string.rep("・", n) .. (if type(pct) == "number" then "　" .. pct .. "%" else "")
			task.wait(0.4)
		end
	end)
	return g
end

-- ふわっと消す
function M.fadeOut(g: ScreenGui, sec: number?)
	local TS = game:GetService("TweenService")
	local t = sec or 0.5
	local info = TweenInfo.new(t)
	for _, d in g:GetDescendants() do
		if d:IsA("ImageLabel") then
			TS:Create(d, info, { ImageTransparency = 1 }):Play()
		elseif d:IsA("TextLabel") then
			TS:Create(d, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		elseif d:IsA("Frame") then
			TS:Create(d, info, { BackgroundTransparency = 1 }):Play()
		end
	end
	task.delay(t + 0.05, function()
		g:Destroy()
	end)
end

return M

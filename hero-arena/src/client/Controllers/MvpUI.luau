--!strict
-- 試合の あとの MVP画面：1位の キャラに カメラが よって、ポーズと 記録（KO・さいだいコンボ・与えたダメージ）を 出す。
-- タップ または 5秒で けっか画面へ
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local TweenService = game:GetService("TweenService")
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local Style = require(script.Parent:WaitForChild("Style"))
local Pose = require(script.Parent:WaitForChild("Pose"))

local rgb, new, corner, stroke, label, image = Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image
local INK, YELLOW = Style.INK, Style.YELLOW
local JP2, EN = Style.JP2, Style.EN

local MvpUI = {}
MvpUI.__index = MvpUI
MvpUI.TIME = 5

-- タイプごとの きめポーズ
local POSE = { beast = "flex", flame = "come", magnet = "cool", plant = "wave", rock = "flex", ice = "cool", volt = "come", slime = "flex", wind = "thumb", galaxy = "cool", shadow = "cool", chrono = "cool", oni = "flex" }

function MvpUI.new(ui: any)
	local self = setmetatable({}, MvpUI)
	self.ui = ui
	local root = new("TextButton", { Name = "Mvp", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 32 }, ui.gui)
	self.root = root
	-- 右がわだけ 暗く（左に 本人が うつる）
	local shade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(8, 4, 18), BorderSizePixel = 0, ZIndex = 32 }, root)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.9), NumberSequenceKeypoint.new(0.62, 0.2), NumberSequenceKeypoint.new(1, 0.05) }) }, shade)
	local box = new("Frame", { Size = UDim2.fromOffset(430, 420), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -30, 0.53, 0), BackgroundTransparency = 1, ZIndex = 33 }, root)
	Style.autoScale(box, 520, 0.5, 1.2)
	self.box = box
	local head = label(box, { Size = UDim2.new(1, 0, 0, 104), Text = "MVP", Font = EN, TextColor3 = YELLOW, TextStrokeTransparency = 1, Rotation = -4, ZIndex = 34 })
	new("UIStroke", { Thickness = 5, Color = INK }, head)
	self.headScale = new("UIScale", {}, head)
	image(box, Art.Icon.crown, { Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(44, -14), Rotation = -16, ZIndex = 35 })
	self.bar = new("Frame", { Size = UDim2.new(1, 0, 0, 76), Position = UDim2.fromOffset(0, 112), ZIndex = 33 }, box)
	corner(self.bar, 12)
	stroke(self.bar, 4)
	self.icon = image(self.bar, "", { Size = UDim2.fromOffset(74, 74), Position = UDim2.fromOffset(4, 1), ZIndex = 35 })
	self.name = label(self.bar, { Size = UDim2.new(1, -96, 0, 40), Position = UDim2.fromOffset(86, 5), Text = "", AutoLocalize = false, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 35 })
	self.job = label(self.bar, { Size = UDim2.new(1, -96, 0, 24), Position = UDim2.fromOffset(86, 46), Text = "", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 35 })
	self.rows = {}
	for i, n in { "KO", "最大コンボ", "与えたダメージ" } do
		local r = new("Frame", { Size = UDim2.new(1, 0, 0, 52), Position = UDim2.fromOffset(0, 200 + (i - 1) * 60), BackgroundColor3 = Style.ROW, BackgroundTransparency = 0.1, ZIndex = 33 }, box)
		corner(r, 10)
		stroke(r, 2.5)
		label(r, { Size = UDim2.new(0.6, -20, 0, 30), Position = UDim2.fromOffset(16, 11), Text = n, Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 34 })
		self.rows[i] = { frame = r, num = label(r, { Size = UDim2.new(0.4, -16, 0, 42), Position = UDim2.new(0.6, 0, 0, 5), Text = "0", AutoLocalize = false, Font = EN, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 34 }) }
	end
	label(box, { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 386), Text = "タップで次へ ▶", Font = JP2, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 34 })
	root.Activated:Connect(function()
		if os.clock() - (self.at or 0) > 0.6 then
			self:finish()
		end
	end)
	return self
end

-- row … けっかの 1行（1位）。after … おわったら よぶ
function MvpUI:show(row: any, after: () -> ())
	local ctx = self.ui.ctx
	self.after = after
	self.at = os.clock()
	local tok = {}
	self.tok = tok
	local jc = JobConfig.get(row.job)
	self.bar.BackgroundColor3 = (jc and jc.Color or Style.PURPLE):Lerp(Color3.new(0, 0, 0), 0.4)
	self.icon.Image = Art.Type[row.job] or ""
	self.name.Text = tostring(row.name)
	self.job.Text = jc and jc.Name or ""
	self.root.Visible = true
	self.ui.hud.Visible = false
	self.headScale.Scale = 2.2
	TweenService:Create(self.headScale, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	ctx.fx:play("cheer", 1, 0.8)
	-- 本人：カメラの ほうを むいて きめポーズ
	local cam = typeof(ctx.cam) == "table" and ctx.cam or nil
	local char = cam and cam:modelOf(row.id)
	if char then
		cam.hero = { model = char, till = os.clock() + MvpUI.TIME + 0.5 }
		Pose.emote(char, POSE[row.job] or "flex", MvpUI.TIME, true)
	end
	-- 記録を 1つずつ 数えあげる
	local vals = { row.kos or 0, row.combo or 0, row.dmg or 0 }
	for i, r in self.rows do
		r.num.Text = ""
		task.delay(0.35 + i * 0.3, function()
			for k = 1, 10 do
				if self.tok ~= tok then
					return
				end
				r.num.Text = tostring(math.floor(vals[i] * k / 10 + 0.5)) .. (i == 3 and "%" or "")
				task.wait(0.03)
			end
			ctx.fx:play("click", 1 + i * 0.12)
		end)
	end
	task.delay(MvpUI.TIME, function()
		if self.tok == tok then
			self:finish()
		end
	end)
end

function MvpUI:finish()
	local after = self.after
	self:stop()
	if after then
		after()
	end
end

-- ロビーへ もどった などで とちゅうで やめる
function MvpUI:stop()
	self.tok, self.after = nil, nil
	if self.root.Visible then
		self.root.Visible = false
		self.ui.hud.Visible = true
		if typeof(self.ui.ctx.cam) == "table" then
			self.ui.ctx.cam.hero = nil
		end
	end
end

return MvpUI

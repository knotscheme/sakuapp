--!strict
-- けっか画面（ぜんぶの モード 共通）：うしろは たたかった ステージ、左に 本人が 大きく、上に つばさ＋リボン＋星、右に 金の わくの せいせき。
-- ながれ：リボン → つばさが ばさっ → 王冠 → 星が 1つずつ → せいせきが すべりこむ。タップで とばせる
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Style = require(script.Parent:WaitForChild("Style"))
local Pose = require(script.Parent:WaitForChild("Pose"))
local Replay = require(script.Parent:WaitForChild("Replay"))

local rgb, new, corner, stroke, label, image = Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image
local INK, YELLOW, JP2, EN = Style.INK, Style.YELLOW, Style.JP2, Style.EN
local GOLD, WHITE = rgb(232, 200, 140), Color3.new(1, 1, 1)
local R = Art.UI.res
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local ResultUI = {}
ResultUI.__index = ResultUI

-- 1位 金・2位 銀・3位 銅
local TIER = { { R.wing, R.wingl, rgb(255, 214, 120) }, { R.wings, R.wingsl, rgb(205, 225, 255) }, { R.wingb, R.wingbl, rgb(255, 175, 120) } }
local GRADE = { S = rgb(255, 205, 60), A = rgb(120, 220, 255), B = rgb(200, 200, 215) }
local TEAM = { red = rgb(150, 40, 50), blue = rgb(40, 80, 170) }

-- かさならない ならび（ボードは よこ 900 いじょう・たて 490 いじょう）：
--  左 HEAD … リボン・星、その 下に 本人／右 … せいせき／下の まん中 … ボタン（攻撃ボタンの 上に おかない）
local HEAD = 0.31
local GUARD = 0.8 -- 出た すぐの 連打では ボタンが きかない（秒）

local function tw(o: Instance, t: number, to: any, style: Enum.EasingStyle?, dir: Enum.EasingDirection?, delay: number?)
	TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, 0, false, delay or 0), to):Play()
end

function ResultUI.new(ui: any)
	local self: any = setmetatable({ ui = ui }, ResultUI)
	local root = new("TextButton", { Name = "Results", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 30 }, ui.gui)
	self.root = root
	-- 暗く：まん中は うすく（ステージと 本人が 見える）
	self.shade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(6, 8, 22), BorderSizePixel = 0, ZIndex = 30 }, root)
	Style.wide(self.shade)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.35, 0.72), NumberSequenceKeypoint.new(0.7, 0.4), NumberSequenceKeypoint.new(1, 0.2) }) }, self.shade)
	local top = new("Frame", { Size = UDim2.new(1, 0, 0.62, 0), BackgroundColor3 = rgb(6, 8, 22), BorderSizePixel = 0, ZIndex = 30 }, root)
	Style.wide(top)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.35, 1) }, top)
	-- 本人が いない とき（落ちた あと など）の 絵
	self.pic = image(root, "", { Size = UDim2.fromScale(0.46, 0.46), SizeConstraint = Enum.SizeConstraint.RelativeYY, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(HEAD, 0.97), ScaleType = Enum.ScaleType.Fit, ZIndex = 31 })

	-- ぜんぶ 同じ 大きさの めやすで（たて 490 ／ よこ 900）
	local board = new("Frame", { Name = "Board", AnchorPoint = Vector2.new(0, 0), BackgroundTransparency = 1, ZIndex = 31 }, root)
	local bs = new("UIScale", {}, board)
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		local s = math.clamp(math.min(vp.Y / 490, vp.X / 900), 0.45, 1.6)
		bs.Scale = s
		board.Size = UDim2.fromScale(1 / s, 1 / s)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()

	-------------------------------------------------- 上：つばさ・リボン・王冠・星
	local head = new("Frame", { Name = "Head", Size = UDim2.fromOffset(10, 10), Position = UDim2.new(HEAD, -5, 0, 0), BackgroundTransparency = 1, ZIndex = 32 }, board)
	self.head = head
	self.rays = image(head, R.rays, { Size = UDim2.fromOffset(720, 720), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(5, 128), ZIndex = 31 })
	self.wings = {}
	for i, side in { -1, 1 } do
		-- つけねが まん中の わく：まわすと つけねから ひらく
		local hinge = new("Frame", { Size = UDim2.fromOffset(10, 10), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(5 + side * 128, 142), BackgroundTransparency = 1, ZIndex = 32 }, head)
		local w = image(hinge, "", { Size = UDim2.fromOffset(200, 192), AnchorPoint = Vector2.new(side > 0 and 0.1 or 0.9, 0.82), Position = UDim2.fromOffset(5, 5), ZIndex = 32 })
		self.wings[i] = { hinge = hinge, img = w, side = side, scale = new("UIScale", {}, hinge) }
	end
	self.ribbon = image(head, "", { Name = "Ribbon", Size = UDim2.fromOffset(356, 144), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(5, 122), ZIndex = 34 })
	self.ribbonScale = new("UIScale", {}, self.ribbon)
	self.title = label(self.ribbon, { Size = UDim2.fromOffset(246, 52), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.35), Text = "", Font = EN, TextColor3 = WHITE, TextStrokeTransparency = 1, ZIndex = 36 })
	new("UIStroke", { Thickness = 3, Color = rgb(20, 16, 40) }, self.title)
	self.titleTint = new("UIGradient", { Rotation = 90 }, self.title)
	self.crown = image(head, R.crown, { Size = UDim2.fromOffset(104, 75), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(5, 78), ZIndex = 35 })
	self.stars = {}
	for i = 1, 3 do
		local mid = i == 2
		local slot = image(head, R.slot, { Size = mid and UDim2.fromOffset(84, 80) or UDim2.fromOffset(70, 67), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(5 + (i - 2) * 82, mid and 210 or 200), Rotation = (i - 2) * 8, ZIndex = 35 })
		local on = image(slot, R.star, { Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 37 })
		local ring = image(slot, R.rays, { Size = UDim2.fromScale(2.6, 2.6), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageTransparency = 1, ZIndex = 36 })
		self.stars[i] = { slot = slot, on = on, ring = ring, scale = new("UIScale", {}, on) }
	end

	-------------------------------------------------- 右：せいせき（金の わく）
	local panel = image(board, R.panel, { Name = "Panel", Size = UDim2.fromOffset(420, 262), AnchorPoint = Vector2.new(1, 1), ZIndex = 33 })
	self.panel = panel
	image(panel, R.orn, { Size = UDim2.fromOffset(136, 45), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -11), ZIndex = 36 })
	self.sub = label(panel, { Size = UDim2.new(1, -60, 0, 21), Position = UDim2.fromOffset(30, 30), Text = "", Font = JP2, TextColor3 = GOLD, ZIndex = 35 })
	self.list = new("Frame", { Name = "List", Size = UDim2.new(1, -52, 0, 124), Position = UDim2.fromOffset(26, 55), BackgroundTransparency = 1, ZIndex = 34 }, panel)
	new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, self.list)
	-- ランク（S・A・B）
	local gr = new("Frame", { Name = "Grade", Size = UDim2.fromOffset(110, 112), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0, 60), BackgroundTransparency = 1, Visible = false, ZIndex = 35 }, panel)
	self.gradeGlow = image(gr, R.rays, { Size = UDim2.fromScale(1.7, 1.7), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56), ImageTransparency = 0.45, ZIndex = 34 })
	self.gradeHead = label(gr, { Size = UDim2.new(1, 0, 0, 18), Text = "ランク", Font = JP2, TextColor3 = GOLD, ZIndex = 36 })
	self.gradeText = label(gr, { Size = UDim2.new(1, 0, 1, -20), Position = UDim2.fromOffset(0, 20), Text = "S", Font = EN, TextStrokeTransparency = 1, ZIndex = 37 })
	new("UIStroke", { Thickness = 4, Color = INK }, self.gradeText)
	self.grade = gr
	self.gradeScale = new("UIScale", {}, gr)
	local line = new("Frame", { Size = UDim2.new(1, -56, 0, 2), Position = UDim2.fromOffset(28, 182), BackgroundColor3 = rgb(200, 160, 90), BorderSizePixel = 0, ZIndex = 35 }, panel)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, line)
	self.chips = new("Frame", { Name = "Chips", Size = UDim2.new(1, -44, 0, 34), Position = UDim2.fromOffset(22, 187), BackgroundTransparency = 1, ZIndex = 35 }, panel)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, self.chips)
	self.note = label(panel, { Size = UDim2.new(1, -60, 0, 18), Position = UDim2.fromOffset(30, 225), Text = "", Font = JP2, TextColor3 = YELLOW, ZIndex = 35 })

	-------------------------------------------------- 下：名ふだ・ボタン
	local plate = image(board, R.btn, { Name = "Plate", Size = UDim2.fromOffset(222, 55), AnchorPoint = Vector2.new(0, 1), ZIndex = 33 })
	self.plate = plate
	self.name = label(plate, { Size = UDim2.new(1, -72, 0, 26), Position = UDim2.fromOffset(36, 7), Text = "", AutoLocalize = false, TextColor3 = GOLD, ZIndex = 35 })
	self.job = label(plate, { Size = UDim2.new(1, -72, 0, 15), Position = UDim2.fromOffset(36, 33), Text = "", Font = JP2, ZIndex = 35 })
	local function btn(text: string, w: number, fn: () -> ()): any
		local b = new("ImageButton", { Size = UDim2.fromOffset(w, 52), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Image = R.btn, AutoButtonColor = true, ZIndex = 34 }, board)
		local t = label(b, { Size = UDim2.new(1, -64, 0, 28), Position = UDim2.fromOffset(32, 12), Text = text, TextColor3 = rgb(255, 232, 180), ZIndex = 35 })
		b.Activated:Connect(function()
			if os.clock() - (self.at or 0) < GUARD then
				return
			end
			ui.ctx.fx:play("click")
			fn()
		end)
		return b, t
	end
	self.okBtn, self.okText = btn("次へ", 208, function()
		self:ok()
	end)
	self.againBtn = btn("もう一度", 196, function()
		local o = self.o
		if o and o.again then
			self:hide()
			o.again()
		end
	end)
	root.Activated:Connect(function()
		self:skip()
	end)
	root:GetPropertyChangedSignal("Visible"):Connect(function()
		if not root.Visible then
			self:_clean()
		end
		if ui.quitBtn then
			ui.quitBtn.Visible = not root.Visible and ui.quitOn == true and ui.mode == "match"
		end
		if ui.powerUi then
			ui:_tickPower()
		end
		if ui.hud then
			ui.hud.Visible = not root.Visible
		end
		if ui.timer then
			ui.timer.Visible = not root.Visible and ui.mode ~= "lobby"
		end
		if ui.touch then
			ui.touch.Enabled = not root.Visible
		end
		ui:_syncHud()
	end)
	-- ゆっくり まわる 光
	RunService.RenderStepped:Connect(function(dt)
		if root.Visible then
			self.rays.Rotation += dt * 9
			self.gradeGlow.Rotation -= dt * 20
		end
	end)
	return self
end

function ResultUI:ok()
	local o = self.o
	self:hide()
	if o and o.ok then
		o.ok()
	end
end

function ResultUI:hide()
	self.root.Visible = false
end

function ResultUI:_loser(m: Model?, job: string?, hr: BasePart)
	local g = m and Replay.ghost(m)
	local r = g and g:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not g or not r then
		return
	end
	-- 足もとの 高さを そろえて、すこし おくへ
	r.CFrame = CFrame.lookAt(Vector3.zero, Vector3.xAxis) + hr.Position + Vector3.new(4.4, (r.Size.Y - hr.Size.Y) / 2, -5)
	g.Parent = workspace
	self.ghost = g
	Pose.show(g, "lose", job, 60)
end

function ResultUI:_clean()
	if self.ghost then
		self.ghost:Destroy()
		self.ghost = nil
	end
	if self.hero then
		Pose.showEnd(self.hero.model)
	end
	self.tok, self.o, self.last = nil, nil, nil
	local cam = self.ui.ctx.cam
	if typeof(cam) == "table" and self.hero and cam.hero == self.hero then
		cam.hero = nil
	end
	self.hero = nil
	for o, v in self.hidden or {} do
		if o:IsA("BasePart") or o:IsA("Decal") then
			(o :: any).LocalTransparencyModifier = v
		else
			(o :: any).Enabled = v
		end
	end
	self.hidden = nil
end

-- 本人 いがいの キャラを しまう（せいせきの うしろに かさならない）。じぶんの 画面だけ。とじたら もどす
function ResultUI:_solo(hero: Model)
	local list = {}
	for _, p in game:GetService("Players"):GetPlayers() do
		table.insert(list, p.Character)
	end
	local bots = workspace:FindFirstChild("Bots")
	for _, m in bots and bots:GetChildren() or {} do
		table.insert(list, m)
	end
	local keep: { [Instance]: any } = {}
	for _, m in list do
		for _, d in m:GetDescendants() do
			if m ~= hero and (d:IsA("BasePart") or d:IsA("Decal")) then
				keep[d] = (d :: any).LocalTransparencyModifier;
				(d :: any).LocalTransparencyModifier = 1
			elseif d:IsA("BillboardGui") or m ~= hero and (d:IsA("ParticleEmitter") or d:IsA("Highlight") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Fire") or d:IsA("Light")) then
				keep[d] = (d :: any).Enabled;
				(d :: any).Enabled = false
			end
		end
	end
	self.hidden = keep
end

-- 1行：左に 名前、右に すうじ
function ResultUI:_stat(i: number, name: string, value: string, wide: number)
	local r = new("Frame", { Size = UDim2.new(1, -wide, 0, 28), BackgroundTransparency = 1, LayoutOrder = i, ZIndex = 34 }, self.list)
	label(r, { Size = UDim2.new(0.62, 0, 0, 21), Position = UDim2.fromOffset(6, 4), Text = name, Font = JP2, TextColor3 = GOLD, TextXAlignment = LEFT, ZIndex = 35 })
	label(r, { Size = UDim2.new(0.38, -10, 0, 24), Position = UDim2.new(0.62, 0, 0, 2), Text = value, AutoLocalize = false, Font = EN, TextXAlignment = RIGHT, ZIndex = 35 })
end

-- 1人：順位・顔・名前・きろく・コイン
function ResultUI:_player(p: any, h: number)
	local mine = p.mine
	local f = new("Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = TEAM[p.team] or mine and rgb(74, 58, 20) or rgb(24, 32, 62), BackgroundTransparency = 0.25, BorderSizePixel = 0, LayoutOrder = p.rank, ZIndex = 34 }, self.list)
	corner(f, 6)
	if mine then
		stroke(f, 1.5, rgb(235, 190, 90))
	end
	label(f, { Size = UDim2.new(0, 24, 1, -6), Position = UDim2.fromOffset(4, 3), Text = tostring(p.rank), AutoLocalize = false, Font = EN, TextColor3 = p.rank == 1 and YELLOW or WHITE, ZIndex = 35 })
	image(f, p.face or "", { Size = UDim2.fromOffset(h - 2, h - 2), Position = UDim2.fromOffset(32, 1), ZIndex = 35 })
	label(f, { Size = UDim2.new(0.42, -h - 38, 0, 20), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, h + 36, 0.5, 0), Text = p.name, AutoLocalize = p.bot == true, Font = JP2, TextXAlignment = LEFT, ZIndex = 35 })
	label(f, { Size = UDim2.new(0.34, 0, 0, 17), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.43, 0.5), Text = p.info or "", Font = JP2, TextColor3 = rgb(215, 222, 245), ZIndex = 35 })
	if p.coins then
		image(f, Art.Icon.coin, { Size = UDim2.fromOffset(20, 20), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), ZIndex = 35 })
		label(f, { Size = UDim2.new(0.22, -30, 0, 19), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -26, 0.5, 0), Text = "+" .. p.coins, AutoLocalize = false, Font = EN, TextColor3 = YELLOW, TextXAlignment = RIGHT, ZIndex = 35 })
	end
end

-- ごほうびの ふだ：絵 ＋ すうじ（かぞえあがる）
function ResultUI:_chip(i: number, c: any): any
	local text = c.n and "+0" or c.text
	local f = new("Frame", { Size = UDim2.fromOffset(c.w or (c.n and 104 or 160), 34), BackgroundColor3 = rgb(12, 18, 42), BorderSizePixel = 0, LayoutOrder = i, ZIndex = 35 }, self.chips)
	corner(f, 8)
	stroke(f, 1.5, rgb(190, 150, 85))
	image(f, c.img or "", { Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(4, 3), ZIndex = 36 })
	local t = label(f, { Name = "T", Size = UDim2.new(1, -42, 0, 22), Position = UDim2.fromOffset(36, 6), Text = text, AutoLocalize = c.n == nil, Font = c.n and EN or JP2, TextColor3 = c.col or YELLOW, ZIndex = 36 })
	return { f = f, t = t, n = c.n, pre = c.pre or "+", post = c.post or "", scale = new("UIScale", {}, f) }
end

--[[ o … title・win・tier（1〜3：つばさの 色）・crown・stars（nil なら 出さない）・sub・stats {名前, 値}・players・chips {img, n | text}・note・grade・
     hero（本人の id）・name・job・again・ok・okText ]]
function ResultUI:show(o: any)
	local ui = self.ui
	for _, box in { self.list, self.chips } do
		for _, c in box:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
	end
	self:_clean()
	self.root.Visible = true
	self.o = o
	local win = o.win == true
	local tier = win and TIER[o.tier or 1] or nil
	local col = tier and tier[3] or rgb(120, 140, 190)
	self.shade.BackgroundColor3 = win and rgb(6, 8, 22) or rgb(14, 14, 20)
	self.rays.ImageColor3 = col
	self.ribbon.Image = win and R.ribwin or R.riblose
	self.title.Text = o.title
	self.titleTint.Color = win and ColorSequence.new(rgb(255, 248, 215), rgb(244, 186, 84)) or ColorSequence.new(rgb(250, 250, 255), rgb(170, 176, 196))
	for i, w in self.wings do
		w.img.Image = tier and tier[i == 1 and 2 or 1] or ""
	end
	self.crown.Image = win and o.crown and R.crown or ""
	for _, s in self.stars do
		s.slot.Visible = o.stars ~= nil
	end
	self.sub.Text = o.sub or ""
	self.note.Text = o.note or ""
	self.okText.Text = o.okText or "次へ"
	-- せいせき
	local lay = self.list:FindFirstChildOfClass("UIListLayout")
	lay.Padding = UDim.new(0, 3)
	for i, s in o.stats or {} do
		self:_stat(i, s[1], tostring(s[2]), o.grade and 124 or 0)
	end
	local n = #(o.players or {})
	for _, p in o.players or {} do
		self:_player(p, math.clamp(math.floor(124 / math.max(n, 1)) - 3, 18, 30))
	end
	self.gradeShown = o.grade ~= nil
	self.grade.Visible = self.gradeShown
	-- 人の ならびの ときは、右上の かどに 小さく
	local small = n > 0
	self.gradeBase = small and 0.72 or 1
	self.grade.Position = small and UDim2.new(1, 8, 0, -40) or UDim2.new(1, -28, 0, 60)
	self.gradeHead.Visible = not small
	if o.grade then
		self.gradeText.Text = o.grade
		self.gradeText.TextColor3 = GRADE[o.grade] or WHITE
		self.gradeGlow.ImageColor3 = GRADE[o.grade] or WHITE
	end
	local chips = {}
	for i, c in o.chips or {} do
		chips[i] = self:_chip(i, c)
	end
	self.chipList = chips
	-- 名ふだ・本人
	local jc = JobConfig.get(o.job)
	self.plate.Visible = o.name ~= nil
	self.name.Text = tostring(o.name or "")
	self.job.Text = o.tag or jc and jc.Name or ""
	local cam = typeof(ui.ctx.cam) == "table" and ui.ctx.cam or nil
	local char = cam and o.hero and cam.modelOf and cam:modelOf(o.hero)
	local hr = char and char:FindFirstChild("HumanoidRootPart")
	self.pic.Visible = not hr or o.out == true
	self.pic.Image = Art.Type[o.job] or ""
	self.pic.ImageColor3 = win and WHITE or rgb(120, 120, 145)
	if hr and not o.out then
		self.hero = { model = char, till = os.clock() + 60 }
		cam.hero = self.hero
		self:_solo(char)
		-- 勝ち・負けの ポーズ（タイプごと。熟練度の 専用ポーズを つけて いれば そちら）
		local up = win or o.champ == true
		Pose.show(char, up and (o.sig and "sig" or "win") or "lose", o.job, 60, function(n: string, p: number?, v: number?)
			ui.ctx.fx:play(n, p, (v or 1) * 0.8)
		end)
		-- 対戦で 負けた とき：1位の うしろに くやしがる じぶん
		if o.loser and o.loser ~= o.hero then
			pcall(self._loser, self, cam:modelOf(o.loser), o.loserJob, hr)
		end
	end
	self.againBtn.Visible = o.again ~= nil
	self.okBtn.Position = UDim2.new(0.5, o.again and 105 or 0, 1, -10)
	self.againBtn.Position = UDim2.new(0.5, -105, 1, -10)
	self:_play(o, win)
end

-- さいごの すがたに する（とばした とき・おわった とき）
function ResultUI:_final()
	local o = self.o
	if not o then
		return
	end
	self.tok = nil
	local win = o.win == true
	self.head.Position = UDim2.new(HEAD, -5, 0, 0)
	self.ribbonScale.Scale = 1
	self.rays.ImageTransparency = win and 0.25 or 0.8
	for _, w in self.wings do
		w.hinge.Rotation, w.scale.Scale, w.img.ImageTransparency = 0, 1, 0
	end
	self.crown.Position, self.crown.Rotation, self.crown.ImageTransparency = UDim2.fromOffset(5, 78), 0, 0
	for i, s in self.stars do
		s.on.Visible = i <= (o.stars or 0)
		s.slot.ImageTransparency = 0
		s.scale.Scale, s.on.ImageTransparency, s.ring.ImageTransparency = 1, 0, 1
	end
	self.panel.Position = UDim2.new(1, -30, 1, -68)
	self.plate.Position = UDim2.new(0, 16, 1, -12)
	self.gradeScale.Scale = self.gradeBase
	self.grade.Visible = self.gradeShown
	for _, c in self.chipList do
		c.f.Visible, c.scale.Scale = true, 1
		if c.n then
			c.t.Text = (c.n >= 0 and c.pre or "") .. c.n .. c.post
		end
	end
end

function ResultUI:skip()
	-- 出た すぐの れんだで とばさない
	if self.tok and os.clock() - self.at > 0.5 then
		self:_final()
	end
end

-- 羽が まう
function ResultUI:_feathers(col: Color3)
	for i = 1, 16 do
		local side = i % 2 == 0 and 1 or -1
		local f = image(self.head, R.feather, { Size = UDim2.fromOffset(13, 32), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(5 + side * math.random(150, 230), math.random(40, 120)), ImageColor3 = WHITE:Lerp(col, 0.35), Rotation = math.random(0, 360), ZIndex = 33 })
		local t = 1.1 + math.random() * 1.1
		local p = f.Position
		tw(f, t, { Position = p + UDim2.fromOffset(side * math.random(20, 190), math.random(110, 300)), Rotation = f.Rotation + side * math.random(120, 320) }, Enum.EasingStyle.Sine)
		tw(f, 0.5, { ImageTransparency = 1 }, nil, nil, t - 0.5)
		task.delay(t + 0.05, function()
			f:Destroy()
		end)
	end
end

function ResultUI:_play(o: any, win: boolean)
	local fx = self.ui.ctx.fx
	self:_final()
	local tok = {}
	self.tok, self.at = tok, os.clock()
	-- はじめの すがた
	self.ribbonScale.Scale = 0
	self.rays.ImageTransparency = 1
	for _, w in self.wings do
		w.hinge.Rotation, w.scale.Scale, w.img.ImageTransparency = w.side * 78, 0.35, 1
	end
	self.crown.ImageTransparency = 1
	for _, s in self.stars do
		s.on.Visible = false
		s.slot.ImageTransparency = 1
	end
	self.panel.Position = UDim2.new(1, 520, 1, -68)
	self.plate.Position = UDim2.new(0, -300, 1, -12)
	self.grade.Visible = false
	for _, c in self.chipList do
		c.f.Visible = false
	end
	local function on(): boolean
		return self.tok == tok
	end
	local function wait(t: number): boolean
		task.wait(t)
		return on()
	end
	task.spawn(function()
		if not wait(0.12) then
			return
		end
		tw(self.ribbonScale, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
		tw(self.rays, 0.5, { ImageTransparency = win and 0.25 or 0.8 })
		for _, s in self.stars do
			tw(s.slot, 0.25, { ImageTransparency = 0 }, nil, nil, 0.1)
		end
		fx:play(win and "heavy" or "click", win and 1 or 0.6, 0.6)
		if not wait(0.24) then
			return
		end
		if win then
			-- つばさ：ちぢんで いた ものが ばさっ、行きすぎて もどる
			for _, w in self.wings do
				w.img.ImageTransparency = 0
				tw(w.scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
				-- おなじ ところの うごきは かさねると 消しあうので、じゅんばんに
				tw(w.hinge, 0.26, { Rotation = w.side * -15 })
				for _, k in { { 0.27, 0.22, 16 }, { 0.5, 0.18, -8 }, { 0.69, 0.25, 0 } } do
					task.delay(k[1], function()
						if self.tok == tok then
							tw(w.hinge, k[2], { Rotation = w.side * k[3] }, Enum.EasingStyle.Sine)
						end
					end)
				end
			end
			fx:play("jump", 0.55, 1)
			self:_feathers((TIER[o.tier or 1] :: any)[3])
			if not wait(0.34) then
				return
			end
			if o.crown then
				self.crown.ImageTransparency = 0
				self.crown.Position, self.crown.Rotation = UDim2.fromOffset(5, 10), -18
				tw(self.crown, 0.36, { Position = UDim2.fromOffset(5, 78), Rotation = 0 }, Enum.EasingStyle.Bounce)
			end
			fx:play("cheer", 1, 0.8)
		end
		tw(self.plate, 0.35, { Position = UDim2.new(0, 16, 1, -12) }, Enum.EasingStyle.Back)
		if not wait(0.3) then
			return
		end
		for i = 1, o.stars or 0 do
			local s = self.stars[i]
			s.on.Visible = true
			s.scale.Scale = 3.2
			s.on.ImageTransparency = 0.6
			tw(s.scale, 0.17, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			tw(s.on, 0.12, { ImageTransparency = 0 })
			if not wait(0.17) then
				return
			end
			s.ring.ImageTransparency = 0
			s.ring.ImageColor3 = rgb(255, 225, 130)
			tw(s.ring, 0.45, { ImageTransparency = 1 })
			fx:play(i == 3 and "heavy" or "coin", 0.9 + i * 0.15, 0.9)
			-- ドン：上の かたまりが ゆれる（3つめは 大きく）
			local p = i == 3 and 13 or 6
			self.head.Position = UDim2.new(HEAD, -5, 0, p)
			tw(self.head, 0.25, { Position = UDim2.new(HEAD, -5, 0, 0) }, Enum.EasingStyle.Elastic)
			if i == 3 then
				self.rays.ImageTransparency = 0
				tw(self.rays, 0.8, { ImageTransparency = 0.25 })
			end
			if not wait(0.13) then
				return
			end
		end
		tw(self.panel, 0.34, { Position = UDim2.new(1, -30, 1, -68) }, Enum.EasingStyle.Back)
		if not wait(0.36) then
			return
		end
		if self.gradeShown then
			self.grade.Visible = true
			self.gradeScale.Scale = self.gradeBase * 2.6
			tw(self.gradeScale, 0.22, { Scale = self.gradeBase }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			fx:play("heavy", 1.2, 0.6)
			if not wait(0.24) then
				return
			end
		end
		for _, c in self.chipList do
			c.f.Visible = true
			c.scale.Scale = 0.3
			tw(c.scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
			fx:play("coin", 1.2, 0.4)
			for k = 1, c.n and 8 or 0 do
				c.t.Text = (c.n >= 0 and c.pre or "") .. math.floor(c.n * k / 8 + 0.5) .. c.post
				if not wait(0.03) then
					return
				end
			end
			if not wait(0.06) then
				return
			end
		end
		self:_final()
	end)
end

return ResultUI

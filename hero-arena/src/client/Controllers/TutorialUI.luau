--!strict
-- 動かして おぼえる チュートリアル：練習部屋で ひとつずつ やってみる
--  * できたら つぎへ すすむ。いつでも スキップできる
--  * あいだは ほかの 人の 攻撃が 当たらない（サーバーの PracticeService "tutor"）
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Art = require(Shared:WaitForChild("Art"))
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Style = require(script.Parent:WaitForChild("Style"))

local new, corner, stroke, label, image, button = Style.new, Style.corner, Style.stroke, Style.label, Style.image, Style.button
local JP2, INK, YELLOW, GREEN = Style.JP2, Style.INK, Style.YELLOW, Style.GREEN
local rgb = Color3.fromRGB
local TOUCH = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local TutorialUI = {}
TutorialUI.__index = TutorialUI

-- keys … キーボードの ふだ   touch … タッチの 絵（stick:むき ／ アイコン名）
-- test(self, fc, dt) … できたか（true で つぎへ）
local function used(...)
	local set = {}
	for _, k in { ... } do
		set[k] = true
	end
	return function(self: any, fc: any): boolean
		return fc.seq ~= self.seq0 and fc.lastKey ~= nil and set[fc.lastKey] == true
	end
end
local function hold(sec: number, on: (any) -> boolean)
	return function(self: any, fc: any, dt: number): boolean
		if on(fc) then
			self.held += dt
		end
		return self.held >= sec
	end
end
TutorialUI.Steps = {
	{ id = "walk", text = "左右に歩いてみよう", keys = { "A", "D" }, touch = { "stick:0", "stick:180" }, test = hold(0.8, function(fc)
		return fc.moveX ~= 0
	end) },
	{ id = "jump", text = "ジャンプ中に、もう1回ジャンプ！", keys = { "Space", "Space" }, touch = { "jump", "jump" }, test = function(self: any, fc: any): boolean
		return fc.airJumps < JobConfig.airJumps(self.ui.ctx.state.job, GameConfig.Move.MaxAirJumps)
	end },
	{ id = "attack", text = "人形に攻撃を3回当てよう", keys = { "J", "J", "J" }, touch = { "attack", "attack", "attack" }, count = 3 },
	{ id = "smash", text = "横をはじいて、すぐ攻撃！ 強いスマッシュが出る（上と下もできる）", keys = { "A / D", "J" }, touch = { "stick:0", "attack" }, test = used("side", "upSm", "downSm") },
	{ id = "low", text = "下を押しながら攻撃！ しゃがんで足元をねらい、2回当てると転ばせる", keys = { "S", "J" }, touch = { "stick:90", "attack" }, test = used("low", "low2") },
	{ id = "special", text = "必殺技を使ってみよう", keys = { "K" }, touch = { "special" }, test = used("special", "special2", "special3", "charge") },
	{ id = "recover", text = "上を押しながら必殺！ 落ちそうな時に使う復帰わざ", keys = { "W", "K" }, touch = { "stick:-90", "special" }, test = used("recover") },
	{ id = "guard", text = "下を長おしして、ガード！", keys = { "S" }, touch = { "stick:90" }, test = hold(0.7, function(fc)
		return fc.guarding == true
	end) },
	{ id = "dash", text = "同じ向きにすばやく2回で、ダッシュ！", keys = { "D", "D" }, touch = { "stick:0", "stick:0" }, test = hold(0.3, function(fc)
		return fc.dashing ~= nil
	end) },
	{ id = "dive", text = "ジャンプして、下を押しながら必殺！ 急降下わざ", keys = { "Space", "S", "K" }, touch = { "jump", "stick:90", "special" }, test = used("downSp") },
	{ id = "ult", text = "奥義ゲージがMAX！ 奥義を放て！", keys = { "L" }, touch = { "burst" }, test = used("ult") },
	{ id = "ko", text = "人形はもうフラフラ！ スマッシュで場外へふっとばせ！", keys = { "A / D", "J" }, touch = { "stick:0", "attack" }, count = 1 },
}

-- はじめての ストーリー1で たたかいながら（人形の かわりに 弱い 敵）
local S = TutorialUI.Steps
TutorialUI.Fight = { S[1], S[2],
	{ id = "attack", text = "敵に攻撃を3回当てよう", keys = { "J", "J", "J" }, touch = { "attack", "attack", "attack" }, count = 3 },
	S[6],
	{ id = "ko", text = "敵はもうフラフラ！ 横をはじいて攻撃、場外へふっとばせ！", keys = { "A / D", "J" }, touch = { "stick:0", "attack" }, count = 1 },
}

function TutorialUI.new(ui: any)
	local self = setmetatable({ ui = ui, list = TutorialUI.Steps, fight = false, on = false, pending = false, step = 0, held = 0, n = 0, seq0 = 0, okAt = nil }, TutorialUI) :: any
	-- ほかの まどと おなじ 枠（もよう・黒い かげ・ななめの 見出し帯）
	local root = new("Frame", { Name = "TutorialCard", Size = UDim2.fromOffset(580, 158), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, ui.top + 14), BackgroundColor3 = Style.PANEL, Visible = false, ZIndex = 24 }, ui.gui)
	corner(root, 14)
	stroke(root, 5)
	Style.autoScale(root, 760, 0.62, 1)
	Style.panelBg(root, 24)
	local sh = new("Frame", { Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(7, 7), BackgroundColor3 = INK, BackgroundTransparency = 0.2, ZIndex = 23 }, root)
	corner(sh, 14)
	local rim = new("Frame", { Name = "Rim", Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4), BackgroundTransparency = 1, ZIndex = 24 }, root)
	corner(rim, 11)
	self.edge = stroke(rim, 2, YELLOW)
	self.root = root
	local head = image(root, Art.UI.header, { Name = "Head", Size = UDim2.new(1, 24, 0, 56), Position = UDim2.fromOffset(-18, -20), ScaleType = Enum.ScaleType.Stretch, ZIndex = 25 })
	image(head, Art.UI.ic.dummy, { Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(14, 4), ZIndex = 26 })
	self.head = label(head, { Size = UDim2.fromOffset(180, 26), Position = UDim2.fromOffset(78, 12), Text = "チュートリアル", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 26 })
	-- すすみぐあい（点）
	local dots = new("Frame", { Size = UDim2.fromOffset(200, 24), Position = UDim2.fromOffset(268, 13), BackgroundTransparency = 1, ZIndex = 26 }, head)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), VerticalAlignment = Enum.VerticalAlignment.Center }, dots)
	self.dots = {}
	for i = 1, #TutorialUI.Steps do
		local d = new("Frame", { Size = UDim2.fromOffset(12, 12), BackgroundColor3 = rgb(90, 70, 120), LayoutOrder = i, ZIndex = 26 }, dots)
		corner(d, 6)
		stroke(d, 2)
		self.dots[i] = d
	end
	self.skip = button(root, "スキップ", Style.GREY, { Name = "Skip", Size = UDim2.fromOffset(112, 40), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 4, 0, -16), ZIndex = 27 })
	self.text = label(root, { Size = UDim2.new(1, -32, 0, 34), Position = UDim2.fromOffset(16, 48), Text = "", ZIndex = 25 })
	-- キーの ふだ
	self.caps = new("Frame", { Size = UDim2.new(1, -32, 0, 50), Position = UDim2.fromOffset(16, 94), BackgroundTransparency = 1, ZIndex = 25 }, root)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, self.caps)
	-- できた！ の しるし
	self.okMark = image(root, Art.UI.ic.check, { Size = UDim2.fromOffset(56, 56), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -8), Visible = false, ZIndex = 27 })
	-- さいご：つぎに どうするか
	self.last = new("Frame", { Size = UDim2.new(1, -32, 0, 54), Position = UDim2.fromOffset(16, 90), BackgroundTransparency = 1, Visible = false, ZIndex = 25 }, root)
	local lobby = button(self.last, "ロビーへ", Style.GREY, { Size = UDim2.new(0.42, -6, 1, 0), ZIndex = 25 })
	local play = button(self.last, "すぐ遊ぶ ▶", GREEN, { Size = UDim2.new(0.58, -6, 1, 0), AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), ZIndex = 25 })
	self.playBtn = play
	self.skip.Activated:Connect(function()
		ui.ctx.fx:play("click")
		if self.fight then
			self:stop()
		else
			self:leave(false)
		end
	end)
	lobby.Activated:Connect(function()
		ui.ctx.fx:play("click")
		self:leave(false)
	end)
	play.Activated:Connect(function()
		ui.ctx.fx:play("click")
		self:leave(true)
	end)
	RunService.Heartbeat:Connect(function(dt)
		self:tick(dt)
	end)
	return self
end

function TutorialUI:_cap(i: number, k: string)
	local box = new("Frame", { Size = UDim2.fromOffset(56, 50), BackgroundTransparency = 1, LayoutOrder = i, ZIndex = 25 }, self.caps)
	image(box, Art.UI.btn.purple, { Size = UDim2.new(1, 8, 1, 6), Position = UDim2.fromOffset(-4, -2), ScaleType = Enum.ScaleType.Stretch, ZIndex = 25 })
	if not TOUCH then
		box.Size = UDim2.fromOffset(math.max(56, 28 + #k * 14), 50)
		label(box, { Size = UDim2.new(1, -12, 1, -16), Position = UDim2.fromOffset(6, 8), Text = k, Font = JP2, TextColor3 = YELLOW, AutoLocalize = false, ZIndex = 26 })
		return
	end
	local rot = string.match(k, "^stick:(%-?%d+)$")
	local img = rot and Art.UI.ic.right or (Art.Icon :: any)[k]
	image(box, img, { Size = UDim2.fromOffset(38, 38), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = rot and tonumber(rot) or 0, ZIndex = 26 })
end

function TutorialUI:_show()
	local st = self.list[self.step]
	self.held, self.n, self.okAt = 0, 0, nil
	self.seq0 = self.ui.ctx.fighter and self.ui.ctx.fighter.seq or 0
	self.okMark.Visible = false
	self.edge.Color = YELLOW
	for i, d in self.dots do
		d.Visible = i <= #self.list
		d.BackgroundColor3 = i < self.step and GREEN or (i == self.step and YELLOW or rgb(90, 70, 120))
	end
	for _, c in self.caps:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	if not st and self.fight then
		self:stop()
		return
	end
	self.last.Visible = st == nil
	self.skip.Visible = st ~= nil
	if not st then
		self.text.Text = "チュートリアルクリア！ 次は本番だ！"
		self.edge.Color = GREEN
		self.ui:_call("tutorialDone")
		return
	end
	self.text.Text = st.text
	for i, k in TOUCH and st.touch or st.keys do
		self:_cap(i, k)
	end
	if self.fight then
		return
	elseif st.id == "ult" then
		self.ui:_call("practiceSet", "max", 1)
	elseif st.id == "ko" then
		self.ui:_call("practiceSet", "tutor", 3)
	end
end

-- 練習部屋に 入ったら はじめる
function TutorialUI:start()
	self.fight, self.list = false, TutorialUI.Steps
	self.pending = false
	self.on = true
	self.step = 1
	self.root.Visible = true
	self.ui.practice.root.Visible = false
	self.ui:_call("practiceSet", "tutor", 1)
	self:_show()
end

-- ストーリー1の 中で はじめる
function TutorialUI:startFight()
	self.pending, self.on = false, true
	self.fight, self.list, self.step = true, TutorialUI.Fight, 1
	self.root.Visible = true
	self:_show()
end

-- 画面が かわった（ロビーへ もどった など）
function TutorialUI:stop()
	if self.on then
		self.on = false
		self.root.Visible = false
		if not self.fight then
			self.ui:_call("tutorialDone")
		end
	end
end

function TutorialUI:leave(play: boolean)
	self:stop()
	self.ui:_call("practice", false)
	if play then
		self.ui:_call("quickPlay", true)
	end
end

-- 当てた（"hit"）・ふっとばした（"ko"）
function TutorialUI:event(kind: string)
	local st = self.on and self.list[self.step]
	if st and st.count and not self.okAt and (st.id == "ko") == (kind == "ko") then
		self.n += 1
	end
end

function TutorialUI:tick(dt: number)
	local st = self.on and self.list[self.step]
	if not st then
		return
	end
	if self.okAt then
		-- 「できた」を 見せてから つぎへ
		if os.clock() >= self.okAt then
			self.step += 1
			self:_show()
		end
		return
	end
	local done
	if st.count then
		done = self.n >= st.count
	else
		local fc = self.ui.ctx.fighter
		done = fc ~= nil and st.test(self, fc, dt)
	end
	if done then
		self.okAt = os.clock() + (st.id == "ult" and 2.6 or 0.9)
		self.okMark.Visible = true
		self.edge.Color = GREEN
		self.dots[self.step].BackgroundColor3 = GREEN
		self.ui.ctx.fx:play("cheer", 1.4, 0.4)
	end
end

return TutorialUI

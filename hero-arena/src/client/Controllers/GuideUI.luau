--!strict
-- はじめての道：左上の ふだ（3/7）と、1つ できる たびに 出る 案内の まど。すすみぐあいは サーバーが きめる
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local RunService = game:GetService("RunService")
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local Config = Shared:WaitForChild("Config")
local GuideConfig = require(Config:WaitForChild("GuideConfig"))
local RaidConfig = require(Config:WaitForChild("RaidConfig"))
local Style = require(script.Parent:WaitForChild("Style"))

local new, corner, stroke, label, image, button = Style.new, Style.corner, Style.stroke, Style.label, Style.image, Style.button
local INK, YELLOW, GREEN = Style.INK, Style.YELLOW, Style.GREEN
local rgb = Color3.fromRGB
local LEFT = Enum.TextXAlignment.Left

local GuideUI = {}
GuideUI.__index = GuideUI

-- まどの 中身。go … 「やってみる」の うごき
local function pages(self: any, n: number): { any }
	local prof = self.ui.ctx.state.profile or {}
	local job = Art.Story[prof.GuideJob] and prof.GuideJob or "beast"
	local ui = self.ui
	if n == 1 then
		return { { img = Art.Story[job], head = "ステージ1に挑もう！", text = "研究所から抜け出そう。最初の敵は弱いから大丈夫！", go = function()
			ui:_call("storyStart", job, 1, 1)
		end } }
	elseif n == 2 then
		return {
			{ img = Art.UI.tut.smash, head = "戦い方のおさらい", rows = {
				{ Art.Icon.attack, "攻撃を当てると、相手の%がふえる" },
				{ Art.UI.ic.power, "%が高い相手ほど、遠くへふっとぶ" },
				{ Art.UI.ic.fall, "場外へ落とせばKO！ 落ちたら空中ジャンプで戻ろう" },
			} },
			{ img = Art.Gacha.bg, char = Art.Char.galaxy, head = "ガチャを引いてみよう！", text = "最初の1回は無料。★4以上が必ず出るよ！", go = function()
				ui:openGacha()
			end },
		}
	elseif n == 3 then
		return { { img = Art.UI.op.top, head = "対戦でコインをかせごう！", text = "人が足りなくてもNPCとすぐ対戦できる。初めての対戦で100コイン！", go = function()
			ui:_call("quickPlay", true)
		end } }
	elseif n == 4 then
		return { { img = Art.Gacha.bg, char = Art.Char.shadow, head = "コインでガチャを引こう！", text = "コインをためてガチャを引けば、新しいキャラが仲間になるかも！", go = function()
			ui:openGacha()
		end } }
	elseif n == 5 then
		return { { img = Art.Story[job], head = "ストーリー3をクリアしよう！", text = "ストーリーを進めるとダイヤがもらえて、新しい仲間も増えるよ", go = function()
			ui:openStory()
		end } }
	elseif n == 6 then
		return { { img = Art.Raid.Key[RaidConfig.today(os.time()).Id], head = "レイドもあるよ！", text = "みんなで巨大ボスに挑戦！ メダルを集めて限定アイテムをゲットしよう", go = function()
			ui:openRaid()
		end } }
	elseif n == 7 then
		return { { img = Art.UI.op.top, head = "友達をさそって対戦しよう！", text = "友達と遊ぶとコインが25%ふえるよ", go = function()
			ui:_call("guideFriend")
			ui:_call("invite")
		end } }
	end
	return { { img = Art.UI.op.top, head = "はじめての道 クリア！", text = "ストーリーを進めて仲間を増やし、友達に自慢しよう！", done = true } }
end

function GuideUI.new(ui: any)
	local self = setmetatable({ ui = ui, live = false, free = false, shown = nil, last = nil, page = 1, list = {} }, GuideUI) :: any
	-- 左上の ふだ
	local chip = new("TextButton", { Name = "GuideChip", Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(330, 74), Position = UDim2.fromOffset(12, ui.top + 4), BackgroundColor3 = Style.PANEL, BackgroundTransparency = 0.05, Visible = false }, ui.gui)
	corner(chip, 14)
	stroke(chip, 4)
	local sc = Style.autoScale(chip, 760, 0.55, 1)
	-- たたんだ クエストの 右に ならべる
	sc:GetPropertyChangedSignal("Scale"):Connect(function()
		chip.Position = UDim2.fromOffset(12 + 92 * sc.Scale, ui.top + 4)
	end)
	chip.Position = UDim2.fromOffset(12 + 92 * sc.Scale, ui.top + 4)
	local rim = new("Frame", { Size = UDim2.new(1, -6, 1, -6), Position = UDim2.fromOffset(3, 3), BackgroundTransparency = 1 }, chip)
	corner(rim, 11)
	self.rim = stroke(rim, 2, YELLOW)
	image(chip, Art.UI.ic.flag, { Size = UDim2.fromOffset(52, 52), Position = UDim2.fromOffset(8, 11) })
	label(chip, { Size = UDim2.fromOffset(160, 22), Position = UDim2.fromOffset(66, 7), Text = "はじめての道", TextColor3 = YELLOW, TextXAlignment = LEFT })
	self.count = label(chip, { Size = UDim2.fromOffset(60, 22), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 7), Text = "", TextXAlignment = Enum.TextXAlignment.Right, AutoLocalize = false })
	self.task = label(chip, { Size = UDim2.new(1, -78, 0, 24), Position = UDim2.fromOffset(66, 30), Text = "", TextXAlignment = LEFT })
	local bar = new("Frame", { Size = UDim2.new(1, -78, 0, 7), Position = UDim2.fromOffset(66, 59), BackgroundColor3 = INK, BorderSizePixel = 0 }, chip)
	corner(bar, 4)
	self.fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GREEN, BorderSizePixel = 0 }, bar)
	corner(self.fill, 4)
	self.chip = chip
	chip.Activated:Connect(function()
		ui.ctx.fx:play("click")
		self:open()
	end)

	-- 案内の まど
	local win, body, close = Style.window(ui.gui, "はじめての道", 720, 370, Art.UI.ic.flag)
	self.win = win
	Style.accent(win, YELLOW)
	local pic = new("Frame", { Size = UDim2.fromOffset(292, 214), Position = UDim2.fromOffset(2, 8), BackgroundColor3 = INK, ClipsDescendants = true, ZIndex = 41 }, body)
	corner(pic, 12)
	stroke(pic, 4)
	self.pic = image(pic, "", { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop, ZIndex = 42 })
	corner(self.pic, 12)
	self.char = image(pic, "", { Size = UDim2.fromScale(1, 1.05), Position = UDim2.fromScale(0, 0), ZIndex = 43 })
	self.head = label(body, { Size = UDim2.new(1, -316, 0, 42), Position = UDim2.fromOffset(312, 6), Text = "", TextColor3 = YELLOW, TextXAlignment = LEFT, TextStrokeTransparency = 1, ZIndex = 42 })
	new("UIStroke", { Thickness = 3, Color = INK }, self.head)
	self.text = label(body, { Size = UDim2.new(1, -322, 0, 96), Position = UDim2.fromOffset(312, 58), Text = "", Font = Style.JP2, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 42 })
	Style.cap(self.text, 25)
	self.rows = {}
	for i = 1, 3 do
		local r = new("Frame", { Size = UDim2.new(1, -316, 0, 50), Position = UDim2.fromOffset(312, 56 + (i - 1) * 56), BackgroundColor3 = rgb(36, 22, 60), BackgroundTransparency = 0.15, ZIndex = 42 }, body)
		corner(r, 10)
		local ic = image(r, "", { Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(6, 5), ZIndex = 43 })
		local tx = label(r, { Size = UDim2.new(1, -62, 1, -8), Position = UDim2.fromOffset(54, 4), Text = "", Font = Style.JP2, TextWrapped = true, TextXAlignment = LEFT, ZIndex = 43 })
		Style.cap(tx, 20)
		self.rows[i] = { frame = r, icon = ic, text = tx }
	end
	-- いま もらった ごほうび
	local got = new("Frame", { Size = UDim2.new(1, -316, 0, 52), Position = UDim2.fromOffset(312, 168), BackgroundColor3 = rgb(70, 45, 110), ZIndex = 42 }, body)
	corner(got, 12)
	stroke(got, 2, YELLOW)
	self.gotIcon = image(got, "", { Size = UDim2.fromOffset(42, 42), Position = UDim2.fromOffset(8, 5), ZIndex = 43 })
	self.gotText = label(got, { Size = UDim2.new(1, -66, 0, 28), Position = UDim2.fromOffset(56, 12), Text = "", TextXAlignment = LEFT, ZIndex = 43 })
	self.got = got
	self.later = button(body, "あとで", Style.GREY, { Size = UDim2.fromOffset(170, 56), Position = UDim2.new(0, 312, 1, -62), ZIndex = 42 })
	self.go = button(body, "やってみる！", GREEN, { Size = UDim2.new(1, -500, 0, 56), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 1, -62), ZIndex = 42 })
	local function shut()
		win.Visible = false
	end
	self.later.Activated:Connect(function()
		ui.ctx.fx:play("click")
		shut()
	end)
	self.go.Activated:Connect(function()
		ui.ctx.fx:play("click")
		if self.page < #self.list then
			self.page += 1
			self:_show()
			return
		end
		shut()
		local p = self.list[self.page]
		if p and p.go then
			p.go()
		end
	end)
	self.close = close

	-- おす ところを さす 矢印（ガチャの 画面の 上にも 出る）
	local ag = new("ScreenGui", { Name = "GuideArrow", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 21, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, ui.gui.Parent)
	pcall(function()
		(ag :: any).ScreenInsets = Enum.ScreenInsets.None
	end)
	self.arrow = image(ag, Art.UI.ic.right, { Name = "Arrow", Size = UDim2.fromOffset(64, 64), AnchorPoint = Vector2.new(1, 0.5), Visible = false })
	RunService.Heartbeat:Connect(function()
		self:_tick()
	end)
	return self
end

function GuideUI:_n(): number
	local prof = self.ui.ctx.state.profile
	return prof and tonumber(prof.Guide) or GuideConfig.Done
end

-- 案内の とちゅうか
function GuideUI:active(): boolean
	local n = self:_n()
	return n >= 1 and n < GuideConfig.Done
end

-- プロフィールが かわった
function GuideUI:refresh()
	local n = self:_n()
	local st = GuideConfig.Steps[n]
	if st then
		self.count.Text = ("%d/%d"):format(n, #GuideConfig.Steps)
		self.task.Text = st.Text
		self.fill.Size = UDim2.fromScale((n - 1) / #GuideConfig.Steps, 1)
	end
	if self.last == nil then
		self.last = n
		if n >= GuideConfig.Done then
			self.shown = n -- まえから いる 人・もう おわった 人
		end
	end
	self.ui:_syncHud()
end

-- ロビーで ほかの まどが ない とき free = true。まだ 見せて いない 案内が あれば 出す
function GuideUI:sync(free: boolean)
	self.free = free
	local on = free and self.live and self:active()
	if on and not self.chip.Visible and self.ui.quest and self.ui.quest.open and not self.tucked then
		self.tucked = true
		self.ui.setQuestOpen(false)
	end
	self.chip.Visible = on
	if free and self.live and self.shown ~= self:_n() and not self.waiting then
		self.waiting = true
		task.delay(0.6, function()
			self.waiting = false
			local n = self:_n()
			if self.free and self.shown ~= n and n >= 1 and not self.ui.myRoom and not self.ui.quickIn then
				self:open(true)
			end
		end)
	end
end

-- fresh … できた ばかり（ごほうびを 見せる）
function GuideUI:open(fresh: boolean?)
	local n = self:_n()
	self.reward = fresh and self.last ~= n and GuideConfig.Steps[n - 1] or nil
	self.shown, self.last = n, n
	self.list, self.page = pages(self, n), 1
	if not fresh then
		self.page = #self.list
	end
	self:_show()
	self.ui:open(self.win)
	if fresh then
		self.ui.ctx.fx:play("cheer", 1.2, 0.6)
	end
end

function GuideUI:_show()
	local p = self.list[self.page]
	local lastPage = self.page == #self.list
	self.pic.Image = p.img or ""
	self.char.Image = p.char or ""
	self.head.Text = p.head
	self.text.Text = p.text or ""
	for i, r in self.rows do
		local d = p.rows and p.rows[i]
		r.frame.Visible = d ~= nil
		if d then
			r.icon.Image, r.text.Text = d[1], d[2]
		end
	end
	local rw = lastPage and self.reward or nil
	local has = rw ~= nil and (rw.Coins or rw.Medals or rw.Item) ~= nil
	self.got.Visible = has
	if rw and has then
		self.gotIcon.Image = rw.Coins and Art.Icon.coin or Art.UI.ic.medal
		self.gotText.Text = rw.Coins and Lang.f("+%d コイン", rw.Coins) or rw.Medals and Lang.f("+%d メダル", rw.Medals) or "称号「脱走者」をゲット！"
	end
	self.later.Visible = lastPage and not p.done
	self.go.Text = not lastPage and "次へ ▶" or p.done and "OK" or "やってみる！"
end

function GuideUI:_tick()
	local t = os.clock()
	if self.chip.Visible then
		self.rim.Transparency = 0.35 + math.sin(t * 4) * 0.35
	end
	-- ガチャの 画面：むりょう（2ばん目）・1回（4ばん目）の ボタンを さす
	local g, n = self.ui.gacha, self:_n()
	local at = nil
	if (n == 2 or n == 4) and g and g.root.Visible and not g.busy and not g.sub.Visible then
		at = (n == 2 or g.freeOk) and g.freeBtn or g.oneBtn
	end
	self.arrow.Visible = at ~= nil
	if at then
		local p, s = at.AbsolutePosition - self.arrow.Parent.AbsolutePosition, at.AbsoluteSize
		self.arrow.Position = UDim2.fromOffset(p.X - 6 - math.abs(math.sin(t * 5)) * 14, p.Y + s.Y / 2)
	end
end

return GuideUI

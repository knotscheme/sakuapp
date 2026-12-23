--!strict
-- スライム・ラッシュ（コインかせぎ）の 画面
--  * まど：ルール・きろく・さんかボタン（まち人数）
--  * しあい中：タイマーの すぐ下に「みんなのコイン」（Roblox の メニュー・チャット・KO 表示・%カードと かさならない）
--  * たおすと コインが カウンターへ とんで「チャリン」
--  * けっか：みんなの 合計 ＝ みんなの ほうび
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local FarmConfig = require(Shared:WaitForChild("Config"):WaitForChild("FarmConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local Style = require(script.Parent:WaitForChild("Style"))

local rgb, new, corner, stroke, label, image, button, autoScale =
	Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image, Style.button, Style.autoScale
local INK, GREEN, YELLOW, GREY = Style.INK, Style.GREEN, Style.YELLOW, Style.GREY
local JP2, EN = Style.JP2, Style.EN

local SLIME_PURPLE = rgb(170, 70, 255)
local SLIME_GREEN = rgb(70, 220, 90)
local GO = rgb(140, 60, 230)

local FarmUI = {}
FarmUI.__index = FarmUI

-- UI で かく スライム（アイコン用）
function FarmUI.slime(parent: Instance, size: number, color: Color3, z: number, props: { [string]: any }?): Frame
	local f = new("Frame", { Size = UDim2.fromOffset(size, size * 0.86), BackgroundColor3 = color, ZIndex = z }, parent)
	for k, v in props or {} do
		(f :: any)[k] = v
	end
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, f)
	new("UIStroke", { Thickness = math.max(2, size / 22), Color = INK }, f)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(150, 150, 170)) }, f)
	local sh = new("Frame", { Size = UDim2.fromScale(0.28, 0.16), Position = UDim2.fromScale(0.16, 0.14), Rotation = -25, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = z + 1 }, f)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, sh)
	for i = -1, 1, 2 do
		local e = new("Frame", { Size = UDim2.fromScale(0.13, 0.24), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + i * 0.16, 0.46), BackgroundColor3 = INK, BorderSizePixel = 0, ZIndex = z + 1 }, f)
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, e)
		local g = new("Frame", { Size = UDim2.fromScale(0.45, 0.3), Position = UDim2.fromScale(0.15, 0.15), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z + 2 }, e)
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, g)
	end
	local mo = new("Frame", { Size = UDim2.fromScale(0.14, 0.07), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.66), BackgroundColor3 = rgb(80, 20, 60), BorderSizePixel = 0, ZIndex = z + 1 }, f)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, mo)
	return f
end

function FarmUI.new(ui: any)
	local self = setmetatable({}, FarmUI)
	self.ui = ui
	self.info = nil :: any
	self.queue = nil :: any
	self.queueAt = 0
	self.total = 0
	self.shown = 0
	self.chain = 0
	self.chainAt = 0
	self:_buildWindow()
	self:_buildCounter()
	return self
end

----------------------------------------------------------------- まど
function FarmUI:_buildWindow()
	local ui = self.ui
	local win, body = Style.window(ui.gui, FarmConfig.Name, 700, 440, Art.Farm.Icon)
	self.win = win
	-- 左：ぷよぷよ スライムの ステージ
	local left = new("Frame", { Size = UDim2.new(0, 300, 1, 0), BackgroundColor3 = rgb(30, 14, 60), ZIndex = 41, ClipsDescendants = true }, body)
	corner(left, 12)
	stroke(left, 4)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(120, 60, 220)), ColorSequenceKeypoint.new(0.7, rgb(40, 20, 90)), ColorSequenceKeypoint.new(1, rgb(20, 10, 40)) }) }, left)
	-- キービジュアル（ネオンの 屋上に スライムと コインの 雨）
	local key = image(left, Art.Farm.Banner, { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop, ZIndex = 42 })
	corner(key, 12)
	local shade = new("Frame", { Size = UDim2.new(1, 0, 0, 70), Position = UDim2.new(0, 0, 1, -70), BackgroundColor3 = INK, BorderSizePixel = 0, ZIndex = 43 }, left)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0.15) }, shade)
	corner(shade, 12)
	local nm = label(left, { Size = UDim2.new(1, -20, 0, 40), Position = UDim2.new(0, 10, 1, -50), Text = "SLIME RUSH", Font = EN, TextColor3 = rgb(140, 255, 120), ZIndex = 44 })
	new("UIStroke", { Thickness = 3, Color = INK }, nm)
	self.demo = {}
	local tag = new("Frame", { Size = UDim2.fromOffset(150, 34), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = YELLOW, Rotation = -5, ZIndex = 45 }, left)
	corner(tag, 8)
	stroke(tag, 3)
	label(tag, { Size = UDim2.new(1, -8, 1, -6), Position = UDim2.fromOffset(4, 3), Text = "コインかせぎ！", TextColor3 = INK, TextStrokeTransparency = 1, ZIndex = 46 })

	-- 右：ルール・きろく・さんか
	local right = new("Frame", { Size = UDim2.new(1, -316, 1, 0), Position = UDim2.fromOffset(316, 0), BackgroundTransparency = 1, ZIndex = 41 }, body)
	local rulesBox = new("Frame", { Size = UDim2.new(1, 0, 0, 152), ZIndex = 42 }, right)
	Style.box(rulesBox)
	local rules = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 42 }, rulesBox)
	new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, rules)
	new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 6) }, rules)
	local lines = {
		{ Art.Icon.timer, Lang.f("%d分間 スライムをたおしまくる！", FarmConfig.Time // 60) },
		{ Art.Icon.coin, Lang.f("1体で %d〜%dコイン（王冠つきは +%d）", FarmConfig.Coins[1], FarmConfig.Coins[2], FarmConfig.Big.Bonus) },
		{ Art.Icon.crown, "みんなの合計が みんなの報酬！" },
		{ Art.UI.ic.vs, Lang.f("%d人まで いっしょに（1人でもOK）", FarmConfig.Size) },
	}
	for i, ln in lines do
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, LayoutOrder = i, ZIndex = 42 }, rules)
		image(row, ln[1] or "", { Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(0, 2), ZIndex = 43 })
		label(row, { Size = UDim2.new(1, -38, 0, 26), Position = UDim2.fromOffset(38, 4), Text = ln[2], Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
	end
	-- きろく
	local rec = new("Frame", { Size = UDim2.new(1, 0, 0, 74), Position = UDim2.fromOffset(0, 162), BackgroundColor3 = rgb(30, 18, 50), ZIndex = 42 }, right)
	Style.box(rec)
	local function stat(i: number, title: string): TextLabel
		local c = new("Frame", { Size = UDim2.new(1 / 3, -4, 1, -10), Position = UDim2.new((i - 1) / 3, 2, 0, 5), BackgroundTransparency = 1, ZIndex = 43 }, rec)
		label(c, { Size = UDim2.new(1, 0, 0, 20), Text = title, Font = JP2, TextColor3 = rgb(210, 200, 240), ZIndex = 43 })
		return label(c, { Size = UDim2.new(1, 0, 0, 36), Position = UDim2.fromOffset(0, 24), Text = "0", Font = EN, TextColor3 = YELLOW, ZIndex = 43 })
	end
	self.best = stat(1, "ベスト")
	self.plays = stat(2, "遊んだ回数")
	self.earned = stat(3, "かせいだ合計")
	self.qText = label(right, { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 272), Text = "", Font = JP2, ZIndex = 42 })
	ui.diamond:daily(right, "farm", 243, { self.qText })
	local go = button(right, "スライム・ラッシュへ！", GO, { Size = UDim2.new(1, 0, 0, 62), Position = UDim2.new(0, 0, 1, -64), ZIndex = 42 })
	go.Activated:Connect(function()
		ui.ctx.fx:play("click")
		if self.queue and self.queue.inQueue then
			self:_toggleJoin() -- むかしの 列から ぬける
		else
			ui:openKindRooms("farm")
		end
	end)
	self.go = go
	self:_tickQueue()
end

function FarmUI:open()
	local ui = self.ui
	ui:open(self.win)
	self:refresh(self.info)
	task.spawn(function()
		local info = ui:_call("farmInfo")
		if info then
			self:refresh(info)
		end
	end)
end

function FarmUI:refresh(info: any?)
	if info then
		self.info = info
	end
	local i = self.info
	local fs = (self.ui.ctx.state.profile or {}).Farm
	self.best.Text = tostring(i and i.best or (fs and fs.Best) or 0)
	self.plays.Text = tostring(i and i.plays or (fs and fs.Plays) or 0)
	self.earned.Text = tostring(i and i.earned or (fs and fs.Earned) or 0)
	self:_tickQueue()
end

function FarmUI:setQueue(q: any)
	self.queue = q
	self.queueAt = os.clock()
	self:_tickQueue()
end

function FarmUI:inQueue(): boolean
	return self.queue ~= nil and self.queue.inQueue == true
end

function FarmUI:_tickQueue()
	local q = self.queue
	if q and q.inQueue then
		local left = q.left and math.max(0, math.ceil(q.left - (os.clock() - self.queueAt))) or nil
		self.qText.Text = Lang.f("仲間を待っています… %d/%d", q.count or 1, q.size or FarmConfig.Size) .. (left and Lang.f("  あと%d秒", left) or "")
		self.qText.TextColor3 = YELLOW
		self.go.Text = "やめる"
		self.go.BackgroundColor3 = GREY
	else
		local n = self.ui.recruitingRooms and self.ui:recruitingRooms("farm") or 0
		if n > 0 then
			self.qText.Text = Lang.f("仲間を募集中の部屋：%d", n)
			self.qText.TextColor3 = YELLOW
		else
			self.qText.Text = "部屋を作って 友だちと出発（1人でもOK）"
			self.qText.TextColor3 = rgb(200, 255, 200)
		end
		self.go.Text = "部屋を作る・入る"
		self.go.BackgroundColor3 = GO
	end
end

function FarmUI:_toggleJoin()
	if self.busy then
		return
	end
	self.busy = true
	local on = not self:inQueue()
	local res = self.ui:_call("farmJoin", on)
	self.busy = false
	if res and res.ok then
		if not on then
			self:setQueue({ inQueue = false })
		elseif not self:inQueue() then
			self:setQueue({ inQueue = true, count = res.info and res.info.count or 1, size = FarmConfig.Size, left = res.info and res.info.qleft })
		end
		if res.info then
			self:refresh(res.info)
		end
	end
end

-- 0.2 秒ごと
function FarmUI:tick()
	if self.win.Visible then
		self:_tickQueue()
		local t = os.clock()
		for _, d in self.demo do
			local hop = math.abs(math.sin(t * 2.4 + d.ph))
			d.f.Position = UDim2.new(d.base.x, 0, d.base.y + 0.12, -hop * 16)
		end
	end
end

----------------------------------------------------------------- しあい中の カウンター
function FarmUI:_buildCounter()
	local ui = self.ui
	-- タイマー（上の まん中 y=10〜60）の すぐ下。左右の 角（Roblox の メニュー）・左の チャット欄・右の KO 表示に かからない
	local c = new("Frame", { Name = "FarmCounter", Size = UDim2.fromOffset(210, 48), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 66), BackgroundColor3 = INK, BackgroundTransparency = 0.15, Visible = false, ZIndex = 12 }, ui.gui)
	corner(c, 24)
	stroke(c, 3, YELLOW)
	self.counterScale = autoScale(c, 720, 0.6, 1)
	local ic = image(c, Art.Icon.coin, { Size = UDim2.fromOffset(52, 52), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(20, 24), ZIndex = 14 })
	self.counterIcon = ic
	label(c, { Size = UDim2.new(1, -60, 0, 14), Position = UDim2.fromOffset(52, 4), Text = "みんなのコイン", Font = JP2, TextColor3 = rgb(230, 220, 255), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13 })
	self.counterText = label(c, { Size = UDim2.new(1, -60, 0, 30), Position = UDim2.fromOffset(52, 16), Text = "0", Font = EN, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13 })
	self.counterPop = new("UIScale", {}, ic)
	-- のこりの スライム（小さく）
	self.counter = c
end

function FarmUI:startMatch()
	self.total = 0
	self.shown = 0
	self.counterText.Text = "0"
	self.counter.Visible = true
	self.chain = 0
end

function FarmUI:endMatch()
	self.counter.Visible = false
end

-- コインが カウンターへ とぶ（world の いちから）
function FarmUI:fly(world: Vector3, coins: number, total: number, mine: boolean)
	local ui = self.ui
	if not self.counter.Visible then
		return
	end
	self.total = math.max(self.total, total)
	local cam = workspace.CurrentCamera
	local sp, on = cam:WorldToViewportPoint(world)
	local tgt = self.counterIcon.AbsolutePosition + self.counterIcon.AbsoluteSize / 2
	local start = on and Vector2.new(sp.X, sp.Y) or Vector2.new(tgt.X, tgt.Y + 120)
	local n = math.clamp(coins, 1, 5)
	local per = coins / n
	-- 「+3」
	if on then
		local plus = label(ui.gui, { Size = UDim2.fromOffset(90, 40), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(start.X, start.Y - 20), Text = "+" .. coins, Font = EN, TextColor3 = mine and YELLOW or Color3.new(1, 1, 1), ZIndex = 26 })
		TweenService:Create(plus, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { Position = UDim2.fromOffset(start.X, start.Y - 60), TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.delay(0.65, function()
			plus:Destroy()
		end)
	end
	local now = os.clock()
	if now - self.chainAt > 1.2 then
		self.chain = 0
	end
	for k = 1, n do
		task.delay((k - 1) * 0.06, function()
			local img = image(ui.gui, Art.Icon.coin, { Size = UDim2.fromOffset(34, 34), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(start.X + math.random(-14, 14), start.Y + math.random(-10, 10)), ZIndex = 27 })
			-- 弧を えがいて すいこまれる
			local p0 = Vector2.new(img.Position.X.Offset, img.Position.Y.Offset)
			local mid = (p0 + tgt) / 2 + Vector2.new(math.random(-80, 80), -60)
			local t0 = os.clock()
			local dur = 0.42 + math.random() * 0.1
			local conn: RBXScriptConnection? = nil
			conn = RunService.RenderStepped:Connect(function()
				local u = math.clamp((os.clock() - t0) / dur, 0, 1)
				local e = u * u
				local a = p0:Lerp(mid, e)
				local b = mid:Lerp(tgt, e)
				local q = a:Lerp(b, e)
				img.Position = UDim2.fromOffset(q.X, q.Y)
				img.Size = UDim2.fromOffset(34 - 10 * e, 34 - 10 * e)
				img.Rotation = u * 360
				if u >= 1 then
					if conn then
						conn:Disconnect()
					end
					img:Destroy()
					self:_arrive(per, k == n)
				end
			end)
		end)
	end
end

-- コインが とどいた：チャリン ＋ カウンターが はねる
function FarmUI:_arrive(per: number, last: boolean)
	local fx = self.ui.ctx.fx
	self.chain += 1
	self.chainAt = os.clock()
	fx:play("coin", 1 + math.min(self.chain, 24) * 0.025, 0.35)
	self.shown = math.min(self.total, self.shown + per)
	if last then
		self.shown = self.total
	end
	self.counterText.Text = tostring(math.floor(self.shown + 0.5))
	self.counterPop.Scale = 1.35
	TweenService:Create(self.counterPop, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

----------------------------------------------------------------- けっか
function FarmUI:showResults(info: any)
	local ui = self.ui
	local fd = info.farm
	local me = fd.me or {}
	ui.resTitle.Text = "SLIME RUSH!"
	ui.resTitle.TextColor3 = YELLOW
	local bits = { Lang.f("みんなの合計 %dコイン", fd.total or 0) }
	if me.none then
		table.insert(bits, Lang.t("今日の報酬は受け取り済み"))
	end
	if me.best then
		table.insert(bits, Lang.t("ベスト更新！"))
	end
	ui.resSub.Text = table.concat(bits, " ・ ")
	for _, row in info.rows or {} do
		local mine = row.id == info.myId
		local fr = new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = mine and rgb(80, 40, 130) or Style.ROW, LayoutOrder = row.rank, ZIndex = 31 }, ui.resList)
		corner(fr, 10)
		stroke(fr, 2, mine and YELLOW or INK)
		label(fr, { Size = UDim2.fromOffset(40, 34), Position = UDim2.fromOffset(6, 6), Text = tostring(row.rank), Font = EN, ZIndex = 32 })
		image(fr, Art.Type[row.job] or "", { Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(52, 6), ZIndex = 32 })
		label(fr, { Size = UDim2.new(0.4, -96, 0, 30), Position = UDim2.fromOffset(92, 8), Text = row.name, Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 32 })
		-- たおした かず（スライムの しるし）
		FarmUI.slime(fr, 30, row.rank % 2 == 0 and SLIME_GREEN or SLIME_PURPLE, 32, { Position = UDim2.new(0.4, 0, 0, 10) })
		label(fr, { Size = UDim2.new(0.2, 0, 0, 26), Position = UDim2.new(0.4, 34, 0, 10), Text = Lang.f("×%d", row.pops or 0), Font = EN, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 32 })
		label(fr, { Size = UDim2.new(0.2, 0, 0, 20), Position = UDim2.new(0.6, 0, 0, 13), Text = Lang.f("ひろった %d", row.found or 0), Font = JP2, TextColor3 = rgb(220, 210, 255), ZIndex = 32 })
		label(fr, { Size = UDim2.new(0.2, -40, 0, 26), Position = UDim2.new(0.8, 0, 0, 10), Text = "+" .. (row.coins or 0), TextColor3 = YELLOW, ZIndex = 32 })
		image(fr, Art.Icon.coin, { Size = UDim2.fromOffset(30, 30), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 8), ZIndex = 33 })
	end
	ui.results.Visible = true
	ui.ctx.fx:play("cheer", 1, 0.7)
	-- 合計を ジャラジャラ かぞえる
	local total = tonumber(fd.total) or 0
	task.spawn(function()
		if me.none then
			return
		end
		local steps = math.clamp(math.floor(total / 7), 1, 20)
		for i = 1, steps do
			if not ui.results.Visible then
				break
			end
			ui.resSub.Text = Lang.f("みんなの合計 %dコイン", math.floor(total * i / steps)) .. (me.best and (" ・ " .. Lang.t("ベスト更新！")) or "")
			ui.ctx.fx:play("coin", 1 + i * 0.03, 0.25)
			task.wait(0.05)
		end
	end)
end

return FarmUI

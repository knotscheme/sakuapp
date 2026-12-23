--!strict
-- 日替わりレイドの 画面：きょうの ボス・ギミック・のこり時間・メダル・週の チャレンジ・さんかボタン
-- しあい中は 上に ボスの HP バー
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local RaidConfig = require(Shared:WaitForChild("Config"):WaitForChild("RaidConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local Style = require(script.Parent:WaitForChild("Style"))

local rgb, new, corner, stroke, label, image, button, autoScale =
	Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image, Style.button, Style.autoScale
local INK, GREEN, RED, YELLOW, GREY = Style.INK, Style.GREEN, Style.RED, Style.YELLOW, Style.GREY
local JP2, EN = Style.JP2, Style.EN

local RaidUI = {}
RaidUI.__index = RaidUI

local function hms(s: number): string
	s = math.max(0, math.floor(s))
	return ("%d:%02d:%02d"):format(s // 3600, (s // 60) % 60, s % 60)
end

function RaidUI.new(ui: any)
	local self = setmetatable({}, RaidUI)
	self.ui = ui
	self.info = nil :: any
	self.infoAt = 0
	self.queue = nil :: any
	self.queueAt = 0
	self:_buildWindow()
	self:_buildBar()
	return self
end

function RaidUI:_buildWindow()
	local ui = self.ui
	local win, body = Style.window(ui.gui, "日替わりレイド", 700, 440, Art.Raid.Gate)
	self.win = win
	-- 左：ボス
	local left = new("Frame", { Size = UDim2.new(0, 320, 1, 0), BackgroundTransparency = 1, ZIndex = 41 }, body)
	local key = image(left, "", { Size = UDim2.fromOffset(320, 180), ScaleType = Enum.ScaleType.Crop, BackgroundColor3 = INK, BackgroundTransparency = 0, ZIndex = 42 })
	corner(key, 12)
	stroke(key, 4)
	self.key = key
	local shade = new("Frame", { Size = UDim2.new(1, 0, 0, 62), Position = UDim2.new(0, 0, 1, -62), BackgroundColor3 = INK, BorderSizePixel = 0, ZIndex = 43 }, key)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0.1) }, shade)
	corner(shade, 12)
	self.bossName = label(key, { Size = UDim2.new(1, -16, 0, 38), Position = UDim2.new(0, 8, 1, -60), Text = "", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44 })
	self.bossSub = label(key, { Size = UDim2.new(1, -16, 0, 20), Position = UDim2.new(0, 8, 1, -24), Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44 })
	local tag = new("Frame", { Size = UDim2.fromOffset(130, 30), Position = UDim2.fromOffset(-8, -10), BackgroundColor3 = RED, Rotation = -6, ZIndex = 45 }, key)
	corner(tag, 8)
	stroke(tag, 3)
	label(tag, { Size = UDim2.fromScale(1, 1), Text = "今日のボス", ZIndex = 46 })
	local gim = new("Frame", { Size = UDim2.fromOffset(320, 78), Position = UDim2.fromOffset(0, 190), BackgroundColor3 = Style.ROW, ZIndex = 42 }, left)
	corner(gim, 10)
	stroke(gim, 3)
	image(gim, Art.Icon.burst or "", { Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(6, 19), ZIndex = 43 })
	self.gimmick = label(gim, { Size = UDim2.new(1, -60, 1, -12), Position = UDim2.fromOffset(52, 6), Text = "", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, ZIndex = 43 })
	-- のこり時間 ＋ あしたの ボス
	local nx = new("Frame", { Size = UDim2.fromOffset(320, 76), Position = UDim2.fromOffset(0, 278), BackgroundColor3 = rgb(30, 18, 50), ZIndex = 42 }, left)
	corner(nx, 10)
	stroke(nx, 3)
	label(nx, { Size = UDim2.new(1, -90, 0, 22), Position = UDim2.fromOffset(10, 6), Text = "次のボスまで", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
	self.leftTime = label(nx, { Size = UDim2.new(1, -90, 0, 38), Position = UDim2.fromOffset(10, 30), Text = "0:00:00", Font = EN, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
	self.nextFace = image(nx, "", { Size = UDim2.fromOffset(60, 60), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), ZIndex = 43, ImageTransparency = 0.15 })
	self.nextName = label(nx, { Size = UDim2.fromOffset(90, 16), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -2, 1, -2), Text = "", ZIndex = 44, TextColor3 = rgb(200, 190, 230) })

	-- 右：メダル・チャレンジ・さんか
	local right = new("Frame", { Size = UDim2.new(1, -336, 1, 0), Position = UDim2.fromOffset(336, 0), BackgroundTransparency = 1, ZIndex = 41 }, body)
	local md = new("Frame", { Size = UDim2.new(1, 0, 0, 60), BackgroundColor3 = Style.ROW, ZIndex = 42 }, right)
	corner(md, 10)
	stroke(md, 3)
	image(md, Art.Raid.Medal, { Size = UDim2.fromOffset(50, 50), Position = UDim2.fromOffset(6, 5), ZIndex = 43 })
	self.medals = label(md, { Size = UDim2.new(0.45, -60, 0, 40), Position = UDim2.fromOffset(60, 10), Text = "0", Font = EN, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
	local ex = button(md, "メダル交換", Style.PURPLE, { Size = UDim2.new(0.5, 0, 0, 44), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), ZIndex = 43 })
	ex.Activated:Connect(function()
		ui.ctx.fx:play("click")
		ui:openShop()
	end)
	self.today = label(right, { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 70), Text = "", Font = JP2, TextWrapped = true, ZIndex = 42 })
	-- 週の チャレンジ
	local wk = new("Frame", { Size = UDim2.new(1, 0, 0, 86), Position = UDim2.fromOffset(0, 120), BackgroundColor3 = Style.ROW, ZIndex = 42 }, right)
	corner(wk, 10)
	stroke(wk, 3)
	self.weekTitle = label(wk, { Size = UDim2.new(1, -16, 0, 24), Position = UDim2.fromOffset(8, 6), Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
	local pips = new("Frame", { Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 34), BackgroundTransparency = 1, ZIndex = 43 }, wk)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, pips)
	self.pips = {}
	for i = 1, RaidConfig.Reward.WeekGoal do
		local p = new("Frame", { Size = UDim2.new(1 / RaidConfig.Reward.WeekGoal, -5, 1, 0), BackgroundColor3 = rgb(50, 40, 70), LayoutOrder = i, ZIndex = 43 }, pips)
		corner(p, 6)
		stroke(p, 2)
		table.insert(self.pips, p)
	end
	self.weekReward = label(wk, { Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(8, 60), Text = Lang.f("5日クリアで +%dコイン ＋ %dメダル", RaidConfig.Reward.WeekCoins, RaidConfig.Reward.WeekMedals), TextColor3 = rgb(210, 200, 240), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
	self.best = label(right, { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 212), Text = "", TextColor3 = rgb(220, 210, 255), ZIndex = 42 })
	self.qText = label(right, { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 272), Text = "4人まで いっしょに挑める（足りない分はNPC）", Font = JP2, TextColor3 = rgb(200, 255, 200), ZIndex = 42 })
	ui.diamond:daily(right, "raid", 243, { self.qText })
	local go = button(right, "レイドに挑む！", RED, { Size = UDim2.new(1, 0, 0, 62), Position = UDim2.new(0, 0, 1, -64), ZIndex = 42 })
	go.Activated:Connect(function()
		ui.ctx.fx:play("click")
		if self.queue and self.queue.inQueue then
			self:_toggleJoin() -- むかしの 列から ぬける
		else
			ui:openKindRooms("raid")
		end
	end)
	self.go = go
end

function RaidUI:_buildBar()
	local ui = self.ui
	local bar = new("Frame", { Name = "BossBar", Size = UDim2.fromOffset(620, 64), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 66), BackgroundTransparency = 1, Visible = false, ZIndex = 12 }, ui.gui)
	self.barScale = autoScale(bar, 760, 0.55, 1)
	local face = new("Frame", { Size = UDim2.fromOffset(64, 64), BackgroundColor3 = INK, ZIndex = 14 }, bar)
	corner(face, 32)
	stroke(face, 4, YELLOW)
	self.barFace = image(face, "", { Size = UDim2.fromScale(1.2, 1.2), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), ZIndex = 15 })
	self.barName = label(bar, { Size = UDim2.new(1, -80, 0, 24), Position = UDim2.fromOffset(74, 0), Text = "", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13 })
	local back = new("Frame", { Size = UDim2.new(1, -74, 0, 30), Position = UDim2.fromOffset(70, 28), BackgroundColor3 = rgb(25, 10, 25), ZIndex = 13 }, bar)
	corner(back, 8)
	stroke(back, 3)
	local lag = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(255, 240, 200), BorderSizePixel = 0, ZIndex = 13 }, back)
	corner(lag, 8)
	local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 14 }, back)
	corner(fill, 8)
	new("UIGradient", { Color = ColorSequence.new(rgb(255, 90, 60), rgb(255, 30, 70)), Rotation = 90 }, fill)
	self.barFill = fill
	self.barLag = lag
	self.barHp = label(back, { Size = UDim2.new(1, -12, 1, -6), Position = UDim2.fromOffset(6, 3), Text = "", Font = EN, ZIndex = 15 })
	local rage = new("Frame", { Size = UDim2.fromOffset(120, 28), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 4, 0, -6), BackgroundColor3 = rgb(200, 20, 60), Rotation = 6, Visible = false, ZIndex = 16 }, bar)
	corner(rage, 8)
	stroke(rage, 3)
	label(rage, { Size = UDim2.fromScale(1, 1), Text = "暴走！", ZIndex = 17 })
	self.barRage = rage
	self.bar = bar
	self.barLast = -1
end

----------------------------------------------------------------- まど
function RaidUI:open()
	local ui = self.ui
	ui:open(self.win)
	self:refresh(self.info)
	task.spawn(function()
		local info = ui:_call("raidInfo")
		if info then
			self:refresh(info)
		end
	end)
end

function RaidUI:refresh(info: any?)
	local t = os.time()
	local boss = RaidConfig.get(info and info.boss) or RaidConfig.today(t)
	if info then
		self.info = info
		self.infoAt = os.clock()
	end
	self.key.Image = Art.Raid.Key[boss.Id] or ""
	self.bossName.Text = boss.Name
	self.bossName.TextColor3 = boss.Color
	self.bossSub.Text = boss.Enrage and Lang.f("%s ・ HP半分で暴走", boss.Sub) or boss.Sub
	self.gimmick.Text = boss.Gimmick
	local nb = RaidConfig.Bosses[(table.find(RaidConfig.Bosses, boss) or 1) % #RaidConfig.Bosses + 1]
	self.nextFace.Image = Art.Raid.Face[nb.Id] or ""
	self.nextName.Text = Lang.f("明日：%s", nb.Name)
	local R = RaidConfig.Reward
	local i = self.info
	self.medals.Text = tostring(i and i.medals or 0)
	if i and i.cleared then
		self.today.Text = "今日はクリア済み！ もう一度挑むとメダルがもらえるよ"
		self.today.TextColor3 = rgb(140, 255, 150)
	else
		self.today.Text = Lang.f("今日の初クリア：+%dコイン ＋ %dメダル", R.FirstCoins + R.Clear, R.FirstMedals)
		self.today.TextColor3 = YELLOW
	end
	local wc = i and i.week or 0
	self.weekTitle.Text = Lang.f("週のチャレンジ  %d / %d", math.min(wc, R.WeekGoal), R.WeekGoal) .. ((i and i.weekDone) and Lang.t("  達成！") or "")
	for k, p in self.pips do
		p.BackgroundColor3 = k <= wc and boss.Color or rgb(50, 40, 70)
	end
	self.best.Text = (i and i.best ~= "" and i.best) and Lang.f("ベスト評価：%s", i.best) or "評価は S・A・B（ダメージ・やられた回数）"
	self:_tickQueue()
	self:tick()
end

function RaidUI:setQueue(q: any)
	self.queue = q
	self.queueAt = os.clock()
	self:_tickQueue()
end

function RaidUI:_tickQueue()
	local q = self.queue
	if q and q.inQueue then
		local left = q.left and math.max(0, math.ceil(q.left - (os.clock() - self.queueAt))) or nil
		self.qText.Text = Lang.f("仲間を探しています… %d/%d", q.count or 1, q.size or RaidConfig.Size) .. (left and Lang.f("  あと%d秒", left) or "")
		self.qText.TextColor3 = YELLOW
		self.go.Text = "やめる"
		self.go.BackgroundColor3 = GREY
	else
		local n = self.ui.recruitingRooms and self.ui:recruitingRooms("raid") or 0
		if n > 0 then
			self.qText.Text = Lang.f("仲間を募集中の部屋：%d", n)
			self.qText.TextColor3 = YELLOW
		else
			self.qText.Text = "部屋を作って 友だちと挑もう（足りない分はNPC）"
			self.qText.TextColor3 = rgb(200, 255, 200)
		end
		self.go.Text = "部屋を作る・入る"
		self.go.BackgroundColor3 = RED
	end
end

function RaidUI:_toggleJoin()
	if self.busy then
		return
	end
	self.busy = true
	local on = not (self.queue and self.queue.inQueue)
	local res = self.ui:_call("raidJoin", on)
	self.busy = false
	if res and res.ok then
		if not on then
			self:setQueue({ inQueue = false })
		elseif not self.queue or not self.queue.inQueue then
			self:setQueue({ inQueue = true, count = res.info and res.info.count or 1, size = RaidConfig.Size, left = res.info and res.info.qleft })
		end
		if res.info then
			self:refresh(res.info)
		end
	end
end

-- 0.2 秒ごと（UI の タイマーから）
function RaidUI:tick()
	if self.win.Visible then
		local left = self.info and (self.info.left - (os.clock() - self.infoAt)) or RaidConfig.secondsLeft(os.time())
		self.leftTime.Text = hms(left)
		if left <= 0 and self.info and os.clock() - self.infoAt > 3 then
			-- ボスが かわった
			self.info = nil
			self:open()
		end
		self:_tickQueue()
	end
end

-- きょう まだ クリアしていない（メニューの しるし）
function RaidUI:needsClear(): boolean
	local prof = self.ui.ctx.state.profile or {}
	local rs = prof.Raid
	return not (rs and rs.Day == RaidConfig.day(os.time()))
end

----------------------------------------------------------------- HP バー
function RaidUI:setBoss(row: any?)
	if not row or not row.maxHp then
		self.bar.Visible = false
		self.barLast = -1
		return
	end
	local cfg = RaidConfig.get(row.boss)
	self.bar.Visible = true
	self.barFace.Image = cfg and Art.Raid.Face[cfg.Id] or ""
	self.barName.Text = cfg and cfg.Name or row.name
	self.barName.TextColor3 = cfg and cfg.Color or Color3.new(1, 1, 1)
	local k = math.clamp(row.hp / math.max(1, row.maxHp), 0, 1)
	self.barFill.Size = UDim2.fromScale(k, 1)
	self.barHp.Text = ("%d / %d"):format(math.ceil(row.hp), row.maxHp)
	if k < self.barLast then
		-- へった ぶんを すこし のこして おいかける
		TweenService:Create(self.barLag, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.25), { Size = UDim2.fromScale(k, 1) }):Play()
		self.bar.Position = UDim2.new(0.5, math.random(-4, 4), 0, 66 + math.random(-2, 2))
		TweenService:Create(self.bar, TweenInfo.new(0.12), { Position = UDim2.new(0.5, 0, 0, 66) }):Play()
	elseif self.barLast < 0 then
		self.barLag.Size = UDim2.fromScale(k, 1)
	end
	self.barLast = k
	self.barRage.Visible = row.enraged == true
end

return RaidUI

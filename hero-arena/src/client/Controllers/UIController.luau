--!strict
-- 画面の 表示。
--  ロビー：コイン、メニュー（タイプ・へや・ショップ・せってい）、へやの まど、あそびかた
--  しあい：タイマー、%カード（奥義ゲージつき）、KO の おしらせ、カウントダウン、奥義カットイン、結果
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
local EvoConfig = require(Shared:WaitForChild("Config"):WaitForChild("EvoConfig"))
local CosmeticConfig = require(Shared:WaitForChild("Config"):WaitForChild("CosmeticConfig"))
local GachaConfig = require(Shared:WaitForChild("Config"):WaitForChild("GachaConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local Gear = require(Shared:WaitForChild("Gear"))
local Mutation = require(Shared:WaitForChild("Mutation"))
local Style = require(script.Parent:WaitForChild("Style"))
local GachaUI = require(script.Parent:WaitForChild("GachaUI"))
local PassUI = require(script.Parent:WaitForChild("PassUI"))
local OfferUI = require(script.Parent:WaitForChild("OfferUI"))
local Portrait = require(script.Parent:WaitForChild("Portrait"))
local RaidUI = require(script.Parent:WaitForChild("RaidUI"))
local FarmUI = require(script.Parent:WaitForChild("FarmUI"))
local DiamondUI = require(script.Parent:WaitForChild("DiamondUI"))
local ShopUI = require(script.Parent:WaitForChild("ShopUI"))
local AvatarUI = require(script.Parent:WaitForChild("AvatarUI"))
local DailyUI = require(script.Parent:WaitForChild("DailyUI"))
local EventUI = require(script.Parent:WaitForChild("EventUI"))
local ResultUI = require(script.Parent:WaitForChild("ResultUI"))
local WeekUI = require(script.Parent:WaitForChild("WeekUI"))
local AdminUI = require(script.Parent:WaitForChild("AdminUI"))
local MasteryUI = require(script.Parent:WaitForChild("MasteryUI"))
local PracticeUI = require(script.Parent:WaitForChild("PracticeUI"))
local TutorialUI = require(script.Parent:WaitForChild("TutorialUI"))
local GuideUI = require(script.Parent:WaitForChild("GuideUI"))
local IntroUI = require(script.Parent:WaitForChild("IntroUI"))
local DiffConfig = require(Shared:WaitForChild("Config"):WaitForChild("DiffConfig"))
local RaidConfig = require(Shared:WaitForChild("Config"):WaitForChild("RaidConfig"))
local BossConfig = require(Shared:WaitForChild("Config"):WaitForChild("BossConfig"))
local FarmConfig = require(Shared:WaitForChild("Config"):WaitForChild("FarmConfig"))
local PassConfig = require(Shared:WaitForChild("Config"):WaitForChild("PassConfig"))
local RankConfig = require(Shared:WaitForChild("Config"):WaitForChild("RankConfig"))
local MarketplaceService = game:GetService("MarketplaceService")

local player = Players.LocalPlayer
local rgb, new, corner, stroke, label, image, button, autoScale =
	Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image, Style.button, Style.autoScale
local INK, PURPLE, GREEN, RED, YELLOW, GREY = Style.INK, Style.PURPLE, Style.GREEN, Style.RED, Style.YELLOW, Style.GREY
local ROBUX = "rbxasset://textures/ui/common/robux.png"
local JP2, EN = Style.JP2, Style.EN

local TOUCH = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local ERR = {
	STAGE_LOCKED = "前のステージをクリアしよう",
	CHAPTER_LOCKED = "ガチャでこのキャラを手に入れると遊べるよ",
	BAD_STAGE = "そのステージはないよ",
	FULL = "今は混んでいるよ。少し待ってね",
	IN_MATCH = "試合中はできないよ",
	NOT_IN_MATCH = "試合はもう終わっているよ",
	LOADING = "読みこみ中… 少し待ってね",
	ROOM_TAKEN = "その部屋はもう使われているよ",
	ROOM_FULL = "満員！",
	TARGET_BUSY = "その人は今、試合中だよ",
	INVITE_WAIT = "さっき招待したよ。少し待ってね",
	NO_HOST = "その部屋には まだだれもいないよ",
	TEAM_FULL = "そのチームはいっぱいです",
	NOT_READY = "みんなが「準備OK」になるまで待ってね",
	NEED_PLAYERS = "あと1人必要だよ（NPCでうめるなら1人でもOK）",
	NO_ARENA = "会場がいっぱい。少し待ってね",
	NO_COINS = "コインが足りないよ",
	FRIEND_OWNED = "そのフレンドはもう持っているよ",
	FRIEND_GONE = "フレンドが同じサーバーにいないよ",
	RAIN_BUSY = "今は降らせられないよ。少し待ってね",
	SOLD_OUT = "この品はもう入れかわったよ",
	NO_DIAMONDS = "ダイヤが足りないよ",
	RUNS_LEFT = "まだ今日の報酬が残っているよ",
	BUY_MAX = "今日の追加はここまで。明日また遊べるよ",
	EGG_BUSY = "いまのたまごがかえってからね",
	EGG_PICK = "中身を選んでね",
	REGION = "お住まいの地域では使えない機能です",
	NEED_PASS = "ゲームパスで手に入るよ",
	NO_MEDALS = "レイドメダルが足りないよ",
	RATE_LIMITED = "ちょっと待ってね",
	NETWORK = "通信がうまくいかなかった",
}
-- 顔アイコン（ストーリーの ボスは せんようの 絵）
local function faceOf(face: any, job: any): string
	local b = BossConfig.get(face)
	return b and b.Face or Art.Type[job] or ""
end
-- ストーリーの 敵：3Dモデルの 顔（ボスと おなじ 絵づくり）
local function foeFace(fo: any): string
	local b = BossConfig.get(fo.Model)
	return b and b.Face or Art.Face3D[fo.Job] or Art.Type[fo.Job] or ""
end
local function errText(e: any): string
	return ERR[e] or "できなかった"
end

local TwistConfig = require(Shared:WaitForChild("Config"):WaitForChild("TwistConfig"))
local twistName: (string) -> string
local UI = {}
UI.__index = UI

-- ctx の 関数を あんぜんに よぶ（まだ ない ときや エラーでも 画面を こわさない）
function UI:_call(name: string, ...)
	local fn = self.ctx[name]
	if type(fn) ~= "function" then
		return nil
	end
	local args = table.pack(...)
	local ok, res = pcall(function()
		return fn(self.ctx, table.unpack(args, 1, args.n))
	end)
	if not ok then
		warn("[UI] " .. name .. ": " .. tostring(res))
		return nil
	end
	return res
end

function UI.new(ctx: any)
	local self = setmetatable({}, UI)
	self.ctx = ctx
	self.mode = "lobby"
	self.timerEnds = 0
	self.cards = {} :: { [number]: any }
	self.rooms = {} :: { any }
	self.myRoom = nil :: any
	self.gui = new("ScreenGui", { Name = "HeroUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 10, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	self.gui.ClipToDeviceSafeArea = false -- 暗い 幕や 帯は 切り欠きの ところまで（Style.wide / bleed）
	self.top = math.max(GuiService.TopbarInset.Max.Y, 58) + 6
	self:_buildTop()
	self:_buildMenu()
	self:_buildHud()
	self:_buildTouch()
	self:_buildResults()
	self:_buildTypeWindow()
	self:_buildRoomWindows()
	self:_buildMyRoom()
	self:_buildQuit()
	self:_buildShop()
	-- うごく ％の きせかえ（バーニング・レインボー など）を HUD で うごかす
	do
		local acc = 0
		game:GetService("RunService").Heartbeat:Connect(function(dt)
			acc += dt
			if acc < 0.05 then
				return
			end
			acc = 0
			for _, c in self.cards or {} do
				local n = c.num and CosmeticConfig.number(c.num)
				if n and n.Anim then
					Style.number(c.pct, c.num, c.numPct or 0)
				end
			end
		end)
	end
	self:_buildSettings()
	self:_buildTutorial()
	self:_buildUltBanner()
	self:_buildTransition()
	self:_buildStory()
	self:_buildQuests()
	self.battle = require(script.Parent:WaitForChild("BattleUI")).new(self)
	self:_buildEmotes()
	self:_buildRank()
	-- ボタンの いちが かわったら %カードを ならべなおす
	for _, g in { self.touchHolder, self.emoteBtn, self.ultMeter } do
		if g then
			g:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
				self:_fitHud()
			end)
			g:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
				self:_fitHud()
			end)
		end
	end
	task.defer(function()
		self:_fitHud()
	end)
	self.gacha = GachaUI.new(self)
	self.diamond = DiamondUI.new(self)
	self.diaWin = self.diamond.win
	self:_placeMoney(false)
	self.avatar = AvatarUI.new(self)
	self.pet = require(script.Parent:WaitForChild("PetUI")).new(self)
	self.daily = DailyUI.new(self)
	self.mastery = MasteryUI.new(self)
	self.pass = PassUI.new(self)
	self.offer = OfferUI.new(self)
	self.news = require(script.Parent:WaitForChild("NewsUI")).new(self)
	self.dailyWin = self.daily.win
	self.event = EventUI.new(self)
	self.raid = RaidUI.new(self)
	self.raidWin = self.raid.win
	self.farm = FarmUI.new(self)
	self.farmWin = self.farm.win
	self.practice = PracticeUI.new(self)
	self.tutorial = TutorialUI.new(self)
	self.guide = GuideUI.new(self)
	self.intro = IntroUI.new(self)
	-- まどが ひらいて いる あいだは メニュー・クエストを かくす（かさならない）
	for _, w in { self.typeWin, self.roomsWin, self.createWin, self.inviteWin, self.kindWin, self.shopWin, self.setWin, self.pet and self.pet.win, self.tutWin, self.storyWin, self.raidWin, self.farmWin, self.diaWin, self.dailyWin, self.event and self.event.win, self.guide and self.guide.win, self.mastery and self.mastery.win, self.pass and self.pass.win, self.rankWin, self.week.win, self.admin.win, self.talk.root, self.unlockUi.root } do
		if w then
			w:GetPropertyChangedSignal("Visible"):Connect(function()
				self:_syncHud()
			end)
		end
	end
	self.scrim = new("Frame", { Name = "Scrim", Size = UDim2.fromScale(3, 3), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = rgb(8, 4, 20), BackgroundTransparency = 0.45, BorderSizePixel = 0, Visible = false, ZIndex = 30 }, self.gui)
	self:_buildPower()
	-- まどごとの 色（ふちの 光）
	for w, col in {
		[self.typeWin] = rgb(170, 90, 255),
		[self.roomsWin] = rgb(70, 170, 255),
		[self.createWin] = rgb(70, 170, 255),
		[self.inviteWin] = rgb(255, 100, 180),
		[self.kindWin] = rgb(255, 80, 100),
		[self.shopWin] = rgb(255, 190, 50),
		[self.setWin] = rgb(150, 160, 200),
		[self.pet.win] = rgb(120, 240, 90),
		[self.tutWin] = rgb(110, 230, 100),
		[self.storyWin] = rgb(255, 150, 50),
		[self.raidWin] = rgb(255, 60, 90),
		[self.farmWin] = rgb(120, 240, 110),
		[self.diaWin] = rgb(190, 170, 255),
		[self.dailyWin] = rgb(255, 200, 70),
		[self.event.win] = rgb(255, 70, 70),
		[self.rankWin] = rgb(255, 220, 80),
		[self.week.win] = rgb(255, 220, 80),
		[self.admin.win] = rgb(255, 90, 110),
	} do
		Style.accent(w, col)
	end
	self:setMode("lobby")
	task.spawn(function()
		while self.gui.Parent do
			self:_tickTimer()
			task.wait(0.2)
		end
	end)
	return self
end

----------------------------------------------------------------- ランク戦
function UI:_buildRank()
	-- 上の ランクの しるし（コインの となり。同じ 紫の 台）。おすと ランキング
	-- スマホの ランク ウィジェット（おすと ランキング）
	local b = self.phoneRankSlot
	local em = new("Frame", { Size = UDim2.fromOffset(54, 54), Position = UDim2.fromOffset(10, 8), BackgroundColor3 = YELLOW, ZIndex = 64 }, b)
	corner(em, 27)
	stroke(em, 3)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(120, 120, 140)) }, em)
	image(em, Art.Icon.trophy, { Size = UDim2.fromScale(0.78, 0.78), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), ZIndex = 65 })
	self.rankEm = em
	label(b, { Size = UDim2.new(1, -150, 0, 18), Position = UDim2.fromOffset(74, 8), Text = "ランク", Font = JP2, TextColor3 = rgb(200, 190, 230), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 64 })
	self.rankName = label(b, { Size = UDim2.new(1, -150, 0, 34), Position = UDim2.fromOffset(74, 26), Text = "ブロンズ", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 64 })
	new("UIStroke", { Thickness = 3, Color = INK }, self.rankName)
	self.rankBP = label(b, { Size = UDim2.fromOffset(90, 30), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -30, 0.5, 0), Text = "0 BP", Font = EN, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 64 })
	label(b, { Size = UDim2.fromOffset(20, 30), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Text = "▶", ZIndex = 64 })
	b.Activated:Connect(function()
		self.ctx.fx:play("click")
		self.setMenuOpen(false)
		self:openRanking()
	end)
	self.rankBadge = b

	local win, base = Style.window(self.gui, "ランキング", 620, 512, Art.Icon.trophy)
	self.rankWin = win
	-- 「今シーズン」タブの 中身（「今週」は WeekUI）
	local body = new("Frame", { Name = "Season", Size = UDim2.new(1, 0, 1, -42), Position = UDim2.fromOffset(0, 42), BackgroundTransparency = 1, ZIndex = 41 }, base)
	-- 自分の ランク（ランクの 色の カード）
	local card = new("Frame", { Size = UDim2.new(1, 0, 0, 120), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 42 }, body)
	corner(card, 14)
	self.rkStroke = stroke(card, 4)
	self.rkGrad = new("UIGradient", { Rotation = 20 }, card)
	local dots = image(card, Art.UI.bg, { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(110, 110), ImageTransparency = 0.6, ZIndex = 42 })
	corner(dots, 14)
	local em = new("Frame", { Size = UDim2.fromOffset(96, 96), Position = UDim2.fromOffset(12, 12), BackgroundColor3 = YELLOW, ZIndex = 43 }, card)
	corner(em, 48)
	stroke(em, 4)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(110, 110, 130)) }, em)
	image(em, Art.Icon.trophy, { Size = UDim2.fromScale(0.8, 0.8), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), ZIndex = 44 })
	self.rkEm = em
	self.rkTier = label(card, { Size = UDim2.new(1, -300, 0, 46), Position = UDim2.fromOffset(122, 8), Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44 })
	new("UIStroke", { Thickness = 3, Color = INK }, self.rkTier)
	self.rkBP = label(card, { Size = UDim2.fromOffset(170, 40), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Text = "", Font = EN, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 44 })
	local barBg = new("Frame", { Size = UDim2.new(1, -136, 0, 24), Position = UDim2.fromOffset(122, 58), BackgroundColor3 = INK, ZIndex = 43 }, card)
	corner(barBg, 12)
	stroke(barBg, 2, Color3.new(1, 1, 1))
	self.rkBar = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = YELLOW, ZIndex = 44 }, barBg)
	corner(self.rkBar, 12)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170)) }, self.rkBar)
	self.rkBarTxt = label(barBg, { Size = UDim2.new(1, -10, 1, -4), Position = UDim2.fromOffset(5, 2), Text = "", Font = EN, ZIndex = 45 })
	self.rkNext = label(card, { Size = UDim2.new(0.55, -122, 0, 26), Position = UDim2.fromOffset(122, 88), Text = "", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44 })
	local endsBox = new("Frame", { Size = UDim2.new(0.45, -12, 0, 26), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 88), BackgroundTransparency = 1, ZIndex = 44 }, card)
	image(endsBox, Art.UI.ic.stopwatch, { Size = UDim2.fromOffset(24, 24), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 1), ZIndex = 44 })
	self.rkEnds = label(endsBox, { Size = UDim2.new(1, -30, 1, 0), Text = "", Font = JP2, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 44 })
	-- ランクの はしご（いまの ランクが 光る）
	local ladder = new("Frame", { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 128), BackgroundTransparency = 1, ZIndex = 42 }, body)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, ladder)
	self.rkLadder = {}
	for i, t in RankConfig.Tiers do
		local pill = new("Frame", { Size = UDim2.new(1 / #RankConfig.Tiers, -6, 1, 0), BackgroundColor3 = t.Color, LayoutOrder = i, ZIndex = 43 }, ladder)
		corner(pill, 10)
		local ps = stroke(pill, 2)
		label(pill, { Size = UDim2.new(1, -6, 0.6, 0), Position = UDim2.fromOffset(3, 1), Text = t.Name, TextColor3 = INK, TextStrokeTransparency = 1, ZIndex = 44 })
		label(pill, { Size = UDim2.new(1, -6, 0.4, -2), Position = UDim2.new(0, 3, 0.6, 0), Text = t.Min .. "+", Font = EN, TextColor3 = INK, TextStrokeTransparency = 1, ZIndex = 44 })
		self.rkLadder[i] = { pill = pill, stroke = ps }
	end
	-- 上位10人
	local listHead = label(body, { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 168), Text = "今シーズンの トップ10", TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42 })
	new("UIStroke", { Thickness = 2, Color = INK }, listHead)
	local list = new("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -198), Position = UDim2.fromOffset(0, 198), BackgroundTransparency = 1, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, ZIndex = 42 }, body)
	new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingRight = UDim.new(0, 8) }, list)
	self.rkList = list
	self.rkEmpty = label(list, { Size = UDim2.new(1, 0, 0, 44), Text = "読みこみ中…", Font = JP2, LayoutOrder = 0, ZIndex = 43 })
	self.week = WeekUI.new(self, base, body)
end

local MEDAL = { Color3.fromRGB(255, 205, 50), Color3.fromRGB(210, 220, 235), Color3.fromRGB(215, 140, 80) }

local function tierGrad(c: Color3): ColorSequence
	return ColorSequence.new(c:Lerp(Color3.new(1, 1, 1), 0.15), c:Lerp(Color3.new(0, 0, 0), 0.55))
end

-- 自分の BP（プロフィールから）
function UI:setRank(r: any)
	local bp = typeof(r) == "table" and tonumber(r.BP) or 0
	local t = RankConfig.tier(bp)
	self.rankName.Text = t.Name
	self.rankName.TextColor3 = t.Color
	self.rankBP.Text = bp .. " BP"
	self.rankEm.BackgroundColor3 = t.Color
	self.myBP = bp
end

function UI:openRanking()
	if self.mode ~= "lobby" then
		return
	end
	self:closeAll()
	self:_fillRanking(nil)
	self:open(self.rankWin)
	task.spawn(function()
		local info = self:_call("getRanking")
		if info and self.rankWin.Visible then
			self:_fillRanking(info)
		end
	end)
end

-- ランキングの 1行。tt … ランクの ふだ（なければ 出さない）
function UI:_rankRow(list: any, i: number, e: any, tt: any)
	local mine = e.id == player.UserId
	local place = tonumber(e.place) or i
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = mine and rgb(90, 60, 140) or Style.ROW, LayoutOrder = i, ZIndex = 43 }, list)
	corner(row, 12)
	stroke(row, mine and 3 or 2, mine and YELLOW or (MEDAL[place] or INK))
	-- 順位（1〜3位は メダルの 色の まる ＋ 王冠）
	local badge = new("Frame", { Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(4, 3), BackgroundColor3 = MEDAL[place] or rgb(60, 45, 85), ZIndex = 44 }, row)
	corner(badge, 20)
	stroke(badge, 2)
	if place == 1 then
		image(badge, Art.Icon.crown, { Size = UDim2.fromOffset(30, 30), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 10), ZIndex = 46 })
	end
	label(badge, { Size = UDim2.fromScale(0.8, 0.7), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Text = tostring(place), Font = EN, TextColor3 = MEDAL[place] and INK or Color3.new(1, 1, 1), TextStrokeTransparency = MEDAL[place] and 1 or 0, ZIndex = 45 })
	local nm = label(row, { Size = UDim2.new(0.52, -56, 0, 32), Position = UDim2.fromOffset(54, 7), Text = tostring(e.name or "?"), Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44 })
	nm.AutoLocalize = false
	if tt then
		-- ランクの 色の ふだ
		local chip = new("Frame", { Size = UDim2.new(0.22, 0, 0, 28), Position = UDim2.new(0.52, 4, 0, 9), BackgroundColor3 = tt.Color, ZIndex = 44 }, row)
		corner(chip, 10)
		stroke(chip, 2)
		label(chip, { Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2), Text = tt.Name, TextColor3 = INK, TextStrokeTransparency = 1, ZIndex = 45 })
	end
	label(row, { Size = UDim2.new(0.26, -14, 0, 32), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 7), Text = tostring(e.bp) .. " BP", Font = EN, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 44 })
end

function UI:_fillRanking(info: any)
	self.week:fill(info and info.week)
	local bp = info and info.bp or self.myBP or 0
	local idx = RankConfig.tierIndex(bp)
	local t = RankConfig.Tiers[idx]
	local nx = RankConfig.Tiers[idx + 1]
	self.rkTier.Text = t.Name
	self.rkTier.TextColor3 = t.Color
	self.rkStroke.Color = t.Color:Lerp(Color3.new(0, 0, 0), 0.4)
	self.rkGrad.Color = tierGrad(t.Color)
	self.rkEm.BackgroundColor3 = t.Color
	self.rkBP.Text = bp .. " BP"
	self.rkBar.BackgroundColor3 = t.Color
	if nx then
		self.rkBar.Size = UDim2.fromScale(math.clamp((bp - t.Min) / (nx.Min - t.Min), 0.04, 1), 1)
		self.rkBarTxt.Text = ("%d / %d"):format(bp, nx.Min)
		self.rkNext.Text = Lang.f("あと %d BP で%s", nx.Min - bp, nx.Name)
	else
		self.rkBar.Size = UDim2.fromScale(1, 1)
		self.rkBarTxt.Text = tostring(bp)
		self.rkNext.Text = "最高ランク！"
	end
	for i, l in self.rkLadder do
		local on = i == idx
		l.stroke.Color = on and Color3.new(1, 1, 1) or INK
		l.stroke.Thickness = on and 4 or 2
		l.pill.BackgroundTransparency = i <= idx and 0 or 0.55
	end
	local ends = info and tonumber(info.ends)
	self.rkEnds.Text = ends and Lang.f("シーズン終了まで %d日", math.max(1, math.ceil(ends / 86400))) or ""
	for _, c in self.rkList:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local top = info and info.top or nil
	self.rkEmpty.Visible = top == nil or #top == 0
	self.rkEmpty.Text = top == nil and "読みこみ中…" or "まだだれもいないよ。1位を目指そう！"
	for i, e in top or {} do
		self:_rankRow(self.rkList, i, e, RankConfig.tier(tonumber(e.bp) or 0))
	end
end

----------------------------------------------------------------- 上
function UI:_buildTop()
	local top = self.top
	local coin = new("Frame", { Size = UDim2.fromOffset(160, 42), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -300, 0, top), BackgroundTransparency = 1 }, self.gui)
	image(coin, Art.UI.btn.purple, { Size = UDim2.new(1, 12, 1, 10), Position = UDim2.fromOffset(-2, -4), ScaleType = Enum.ScaleType.Stretch })
	image(coin, Art.Icon.coin, { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(-14, -3) })
	self.coin = label(coin, { Size = UDim2.new(1, -50, 1, -8), Position = UDim2.fromOffset(38, 4), Text = "0", Font = EN, TextXAlignment = Enum.TextXAlignment.Left })
	self.coinScale = autoScale(coin, 720, 0.6, 1)
	self.coinFrame = coin
	self.coinScale:GetPropertyChangedSignal("Scale"):Connect(function()
		self:_placeMoney()
	end)

	-- タイトル（ロビーに 来た ときだけ 大きく）
	local title = new("Frame", { Size = UDim2.fromOffset(420, 160), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, top - 14), BackgroundTransparency = 1 }, self.gui)
	autoScale(title, 900, 0.45, 1)
	image(title, Art.Banner, { Size = UDim2.fromScale(1, 1), Rotation = -2 })
	label(title, { Size = UDim2.fromScale(0.6, 0.3), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Text = GameConfig.TitleEn, Font = EN, TextColor3 = rgb(120, 40, 200), TextStrokeTransparency = 1, Rotation = -2 })
	label(title, { Size = UDim2.fromScale(0.42, 0.1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.6), Text = GameConfig.Title, TextColor3 = rgb(40, 20, 60), TextStrokeTransparency = 1, Rotation = -2 })
	self.title = title

	self.feed = new("Frame", { Size = UDim2.fromOffset(300, 200), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, top), BackgroundTransparency = 1 }, self.gui)
	new("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }, self.feed)
	autoScale(self.feed, 720, 0.6, 1)

	self.big = label(self.gui, { Size = UDim2.fromOffset(600, 160), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Text = "", Font = EN, TextColor3 = YELLOW, Visible = false, ZIndex = 20 })
	autoScale(self.big, 700, 0.5, 1)

	-- おしらせ（アイコン ＋ 文字を まんなかに ならべる）
	local tf = new("Frame", { Name = "Toast", Size = UDim2.fromOffset(640, 38), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, top + 58), BackgroundTransparency = 1, Visible = false, ZIndex = 60 }, self.gui)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, tf)
	self.toastIcon = image(tf, "", { Size = UDim2.fromOffset(38, 38), LayoutOrder = 1, ZIndex = 60, Visible = false })
	self.toast = label(tf, { Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, TextSize = 26, LayoutOrder = 2, Text = "", ZIndex = 60 })
	self.toastFrame = tf
	autoScale(tf, 700, 0.6, 1)

	local tm = new("Frame", { Size = UDim2.fromOffset(140, 50), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), BackgroundTransparency = 1, Visible = false }, self.gui)
	image(tm, Art.UI.btn.purple, { Size = UDim2.new(1, 14, 1, 10), Position = UDim2.fromOffset(-4, -4), ScaleType = Enum.ScaleType.Stretch })
	autoScale(tm, 720, 0.6, 1)
	image(tm, Art.Icon.timer, { Size = UDim2.fromOffset(52, 52), Position = UDim2.fromOffset(-14, -2) })
	self.timerText = label(tm, { Size = UDim2.new(1, -44, 1, -8), Position = UDim2.fromOffset(38, 4), Text = "3:00", Font = EN })
	self.timer = tm

	-- フラッシュ（奥義・KO）
	-- 画面 ぜんたいを おおう 演出用（iPhone の はしまで うめる）
	self.fxGui = new("ScreenGui", { Name = "HeroFx", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 4 }, player:WaitForChild("PlayerGui"))
	self.flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 50, Active = false }, self.fxGui)
end

-- コインと ダイヤ：画面の いちばん 上の 右はし（スマホの 上・Roblox の メニューと おなじ 高さ）。ロビーでは よこ ならび、まどが ひらいて いる ときは 右はしに たて ならび
function UI:_placeMoney(open: boolean?)
	if open == nil then
		open = self.moneyOpen == true
	end
	self.moneyOpen = open
	local s = self.coinScale.Scale
	local dia = self.diamond and self.diamond.topFrame
	if dia then
		dia.Position = open and UDim2.fromOffset(10, 52) or UDim2.fromOffset(192, 0)
	end
	-- 18＝画面の はし、194＝コインの 右に はみだす ダイヤの ぶん
	self.coinFrame.Position = UDim2.new(1, open and -(18 + 12 * s) or -(18 + 194 * s), 0, math.floor((self.top - 6) / 2 - 21 * s))
end

----------------------------------------------------------------- ロビーの メニュー（左）
-- 右の ボタン（メニュー・アバター・パス）は 絵 66・文字 20 で そろえる
function UI:_menuText(b: Instance, text: string)
	local t = label(b, { Name = "Text", Size = UDim2.fromOffset(86, 20), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 65), Text = text, TextStrokeTransparency = 1, ZIndex = 2 })
	new("UIStroke", { Thickness = 2.5, Color = INK }, t)
	return t
end

function UI:_buildMenu()
	local top = self.top
	-------------------------------------------------- 右上：スマホの アイコン
	-- 右上（左上は Roblox の メニュー・チャット、右の まん中は Roblox の 録画ボタン）
	local m = new("Frame", { Name = "Menu", Size = UDim2.fromOffset(58, 64), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, top - 10), BackgroundTransparency = 1 }, self.gui)
	autoScale(m, 720, 0.6, 1)
	self.menu = m
	local pb = Style.artButton(m, Art.UI.part.phone, { Name = "PhoneBtn", Size = UDim2.fromOffset(66, 66), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0) }, { Color3.fromRGB(120, 40, 200) })
	-- おしらせの 赤い まる
	local dot = new("Frame", { Name = "Dot", Size = UDim2.fromOffset(20, 20), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -14, 0, 14), BackgroundColor3 = RED, Visible = false, ZIndex = 3 }, pb)
	corner(dot, 10)
	stroke(dot, 2, Color3.new(1, 1, 1))
	self.phoneDot = dot
	self:_menuText(pb, "メニュー")
	-------------------------------------------------- スマホの 下：アバターショップへ すぐ 行く ボタン
	local ab = new("ImageButton", { Name = "AvatarBtn", Size = UDim2.fromOffset(66, 84), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 94), BackgroundTransparency = 1, AutoButtonColor = false }, m)
	image(ab, Art.UI.ic.avatar, { Size = UDim2.fromOffset(66, 66) })
	self:_menuText(ab, "アバター")
	local asc = new("UIScale", {}, ab)
	ab.MouseButton1Down:Connect(function()
		asc.Scale = 0.9
	end)
	ab.MouseButton1Up:Connect(function()
		asc.Scale = 1
	end)
	ab.MouseLeave:Connect(function()
		asc.Scale = 1
	end)
	ab.Activated:Connect(function()
		self.ctx.fx:play("click")
		self:openAvatar()
	end)
	self.avatarBtn = ab

	-------------------------------------------------- スマホの 画面（ひらくと 下から すっと 出る）
	local shade = new("TextButton", { Name = "PhoneShade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 60 }, self.gui)
	Style.wide(shade)
	local phone = new("Frame", { Name = "Phone", Size = UDim2.fromOffset(340, 618), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), BackgroundColor3 = rgb(18, 12, 28), Visible = false, ZIndex = 61 }, self.gui)
	corner(phone, 44)
	stroke(phone, 5)
	local phSc = Style.autoScale(phone, 690, 0.5, 1)
	-- ふちの 光（すこし 立体に）
	local rim = new("Frame", { Size = UDim2.new(1, -6, 1, -6), Position = UDim2.fromOffset(3, 3), BackgroundTransparency = 1, ZIndex = 61 }, phone)
	corner(rim, 42)
	stroke(rim, 2, rgb(90, 80, 120))
	local scr = new("Frame", { Name = "Screen", Size = UDim2.new(1, -24, 1, -24), Position = UDim2.fromOffset(12, 12), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, ZIndex = 62 }, phone)
	corner(scr, 34)
	new("UIGradient", { Rotation = 140, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(110, 40, 200)), ColorSequenceKeypoint.new(0.55, rgb(40, 30, 110)), ColorSequenceKeypoint.new(1, rgb(20, 70, 110)) }) }, scr)
	local dots = image(scr, Art.UI.bg, { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(120, 120), ImageTransparency = 0.75, ZIndex = 62 })
	corner(dots, 34)
	-- ノッチと ステータスバー（時計・電波・電池）
	local isl = new("Frame", { Size = UDim2.fromOffset(96, 24), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 66 }, scr)
	corner(isl, 12)
	local clock = label(scr, { Size = UDim2.fromOffset(80, 22), Position = UDim2.fromOffset(22, 9), Text = "12:00", Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 1, ZIndex = 65 })
	local sig = new("Frame", { Size = UDim2.fromOffset(58, 22), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 9), BackgroundTransparency = 1, ZIndex = 65 }, scr)
	for i = 0, 3 do
		local h = 6 + i * 3
		new("Frame", { Size = UDim2.fromOffset(4, h), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, i * 6, 1, -4), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 65 }, sig)
	end
	local bat = new("Frame", { Size = UDim2.fromOffset(26, 13), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 2), BackgroundTransparency = 1, ZIndex = 65 }, sig)
	corner(bat, 4)
	stroke(bat, 2, Color3.new(1, 1, 1))
	local batFill = new("Frame", { Size = UDim2.new(0.75, -4, 1, -4), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = GREEN, BorderSizePixel = 0, ZIndex = 65 }, bat)
	corner(batFill, 2)

	local body = new("Frame", { Name = "Body", Size = UDim2.new(1, -28, 1, -84), Position = UDim2.fromOffset(14, 44), BackgroundTransparency = 1, ZIndex = 63 }, scr)
	new("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, body)
	-- ウィジェット（大きい 横長の タイル）
	local function widget(order: number, color: Color3, h: number): TextButton
		local w = new("TextButton", { Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = color, Text = "", AutoButtonColor = false, LayoutOrder = order, ZIndex = 63 }, body)
		corner(w, 18)
		stroke(w, 3)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(150, 150, 170)) }, w)
		local wsc = new("UIScale", {}, w)
		w.MouseButton1Down:Connect(function()
			wsc.Scale = 0.95
		end)
		w.MouseButton1Up:Connect(function()
			wsc.Scale = 1
		end)
		w.MouseLeave:Connect(function()
			wsc.Scale = 1
		end)
		return w
	end
	-- すぐ遊ぶ
	local qw = widget(1, RED, 78)
	image(qw, Art.UI.ic.start, { Size = UDim2.fromOffset(60, 60), Position = UDim2.fromOffset(10, 9), ZIndex = 64 })
	local qt = label(qw, { Size = UDim2.new(1, -90, 0, 34), Position = UDim2.fromOffset(78, 10), Text = "すぐ遊ぶ", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 64 })
	new("UIStroke", { Thickness = 3, Color = INK }, qt)
	self.phoneQuickSub = label(qw, { Size = UDim2.new(1, -90, 0, 22), Position = UDim2.fromOffset(78, 46), Text = "人が足りなくても NPCで すぐ対戦", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 64 })
	label(qw, { Size = UDim2.fromOffset(30, 40), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Text = "▶", ZIndex = 64 })
	qw.Activated:Connect(function()
		self.ctx.fx:play("click")
		self.setMenuOpen(false)
		self:_call("quickPlay", not self.quickIn)
	end)
	self.phoneQuick = qw
	-- スライム・ラッシュ（コインかせぎ）
	local fw = widget(2, rgb(140, 60, 230), 58)
	local fsl = image(fw, Art.Farm.Icon, { Size = UDim2.fromOffset(60, 60), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), ZIndex = 64 })
	corner(fsl, 14)
	stroke(fsl, 2)
	local ft = label(fw, { Size = UDim2.new(1, -120, 0, 28), Position = UDim2.fromOffset(84, 5), Text = "スライム・ラッシュ", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 64 })
	new("UIStroke", { Thickness = 3, Color = INK }, ft)
	label(fw, { Size = UDim2.new(1, -120, 0, 18), Position = UDim2.fromOffset(84, 34), Text = "コインかせぎ・4人まで", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 64 })
	image(fw, Art.Icon.coin, { Size = UDim2.fromOffset(36, 36), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), ZIndex = 64 })
	fw.Activated:Connect(function()
		self.ctx.fx:play("click")
		self.setMenuOpen(false)
		self:openFarm()
	end)
	self.phoneFarm = fw
	self.phoneFarmSlime = fsl
	-- 練習部屋（いつでも 入れる）
	local pw = widget(3, rgb(30, 130, 170), 46)
	image(pw, Art.UI.ic.dummy, { Size = UDim2.fromOffset(38, 38), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 20, 0.5, 0), ZIndex = 64 })
	local pt = label(pw, { Size = UDim2.new(1, -130, 0, 28), Position = UDim2.fromOffset(84, 9), Text = "練習部屋", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 64 })
	new("UIStroke", { Thickness = 3, Color = INK }, pt)
	label(pw, { Size = UDim2.fromOffset(26, 30), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Text = "▶", ZIndex = 64 })
	pw.Activated:Connect(function()
		self.ctx.fx:play("click")
		self.setMenuOpen(false)
		self:_call("practice", true)
	end)
	-- ランク（_buildRank で 中身を 入れる）
	self.phoneRankSlot = widget(4, rgb(60, 40, 110), 70)

	-- アプリ（4つ ならび）
	local items = new("Frame", { Name = "Apps", Size = UDim2.new(1, 0, 0, 200), BackgroundTransparency = 1, LayoutOrder = 5, ZIndex = 63 }, body)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(66, 94), CellPadding = UDim2.fromOffset(8, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, items)
	self.menuItems = items
	local function item(order: number, img: string, text: string, color: Color3, fn: () -> ())
		local cell = new("Frame", { BackgroundTransparency = 1, LayoutOrder = order, ZIndex = 63 }, items)
		local b = new("ImageButton", { Size = UDim2.fromOffset(62, 62), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), BackgroundColor3 = color, AutoButtonColor = true, ZIndex = 63 }, cell)
		corner(b, 16)
		stroke(b, 3)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(140, 140, 160)) }, b)
		local shine = new("Frame", { Size = UDim2.new(1, -10, 0.38, 0), Position = UDim2.fromOffset(5, 4), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.78, BorderSizePixel = 0, ZIndex = 63 }, b)
		corner(shine, 10)
		image(b, img, { Name = "Icon", Size = UDim2.fromOffset(46, 46), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 64 })
		label(cell, { Size = UDim2.new(1, 8, 0, 22), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 66), Text = text, Font = JP2, ZIndex = 63 })
		b.Activated:Connect(function()
			self.ctx.fx:play("click")
			self.setMenuOpen(false)
			fn()
		end)
		return b
	end
	local function setOpen(on: boolean)
		local was = phone.Visible
		self.menuOpen = on
		items.Visible = on
		shade.Visible = on
		phone.Visible = on
		if on then
			clock.Text = os.date("%H:%M") :: string
			if not was then
				local base = phSc:GetAttribute("Base") or phSc.Scale
				phone.Position = UDim2.fromScale(0.5, 0.75)
				phSc.Scale = base * 0.9
				TweenService:Create(phone, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.5, 0.52) }):Play()
				TweenService:Create(phSc, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = base }):Play()
			end
		end
	end
	self.setMenuOpen = setOpen
	pb.Activated:Connect(function()
		self.ctx.fx:play("click")
		setOpen(not phone.Visible)
	end)
	shade.Activated:Connect(function()
		setOpen(false)
	end)
	-- ホームバー（おすと とじる）
	local home = new("TextButton", { Size = UDim2.fromOffset(120, 22), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), BackgroundTransparency = 1, Text = "", ZIndex = 66 }, scr)
	local hb = new("Frame", { Size = UDim2.fromOffset(110, 6), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 66 }, home)
	corner(hb, 3)
	home.Activated:Connect(function()
		self.ctx.fx:play("click")
		setOpen(false)
	end)
	self.phone = phone

	self.menuStory = item(1, Art.UI.ic.story, "ストーリー", rgb(220, 120, 20), function()
		self:openStory()
	end)
	-- 日替わりレイド（きょうの ボスの 顔）
	local today = RaidConfig.today(os.time())
	local rb = item(2, Art.Raid.Face[today.Id] or Art.Raid.Gate, "レイド", rgb(190, 30, 50), function()
		self:openRaid()
	end)
	local rIcon = (rb :: any).Icon :: ImageLabel
	rIcon.Size = UDim2.fromOffset(58, 58)
	self.menuRaidIcon = rIcon
	local rbg = new("Frame", { Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -2, 0, 2), BackgroundColor3 = RED, Visible = false, ZIndex = 66 }, rb)
	corner(rbg, 13)
	stroke(rbg, 2, Color3.new(1, 1, 1))
	label(rbg, { Size = UDim2.fromScale(1, 1), Text = "!", Font = EN, ZIndex = 67 })
	self.raidBadge = rbg
	self.menuType = item(3, Art.Type.beast, "タイプ", rgb(80, 50, 150), function()
		self:open(self.typeWin)
	end)
	self.menuRoom = item(4, Art.UI.ic.vs, "部屋", rgb(40, 120, 220), function()
		self:openRooms()
	end)
	local gb = item(5, Art.Char.galaxy or Art.UI.ic.dna, "ガチャ", rgb(30, 160, 100), function()
		self:openGacha()
	end)
	local gIcon = (gb :: any).Icon :: ImageLabel
	gIcon.Size = UDim2.fromOffset(60, 60)
	-- むりょうガチャが ひける ときの しるし
	local fb = new("Frame", { Size = UDim2.fromOffset(44, 20), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -6, 0, 2), BackgroundColor3 = RED, Rotation = 10, Visible = false, ZIndex = 66 }, gb)
	corner(fb, 8)
	stroke(fb, 2, Color3.new(1, 1, 1))
	label(fb, { Size = UDim2.fromScale(1, 1), Text = "FREE", Font = EN, ZIndex = 67 })
	self.gachaBadge = fb
	item(6, Art.UI.ic.shop, "ショップ", rgb(230, 160, 20), function()
		self:openShop()
	end)
	item(7, Art.UI.ic.gift, "招待", rgb(230, 70, 150), function()
		self:_call("invite")
	end)
	item(8, Art.Icon.gear, "設定", rgb(90, 90, 115), function()
		self:open(self.setWin)
	end)
	-- おしらせ（レイド・むりょうガチャ）が あれば スマホに 赤い まる
	task.spawn(function()
		while m.Parent do
			dot.Visible = rbg.Visible or fb.Visible
			if dot.Visible then
				dot.Size = UDim2.fromOffset(20 + math.abs(math.sin(os.clock() * 4)) * 4, 20 + math.abs(math.sin(os.clock() * 4)) * 4)
			end
			if phone.Visible then
				clock.Text = os.date("%H:%M") :: string
			end
			task.wait(0.1)
		end
	end)
	setOpen(false)

	-- ゲートの 前に 立つと 出る ボタン
	local gp = button(self.gui, "", RED, { Size = UDim2.fromOffset(260, 56), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), Visible = false, ZIndex = 10 })
	autoScale(gp, 620, 0.6, 1)
	gp.Activated:Connect(function()
		if self:anyOpen() then
			return
		end
		self.ctx.fx:play("click")
		if self.gateKind == "lab" then
			self:openGacha()
		elseif self.gateKind == "raid" then
			self:openRaid()
		elseif self.gateKind == "story" then
			self:openStory()
		elseif self.gateKind == "farm" then
			self:openFarm()
		elseif self.gateKind == "practice" then
			self:_call("practice", true)
		elseif self.gateKind == "room" then
			self:openRooms()
		end
	end)
	self.gatePrompt = gp

	-- すぐ遊ぶ（NPCで うめて すぐ 対戦）：ロビーの 下まん中
	-- スマホは 左下（スティックの すぐ上は さけて）、PC は 操作ヘルプの 上
	local qp = button(self.gui, "すぐ遊ぶ ▶", RED, { Name = "QuickPlay", Size = UDim2.fromOffset(200, 56), AnchorPoint = Vector2.new(0, 1), Position = TOUCH and UDim2.new(0, 16, 1, -16) or UDim2.new(0, 16, 1, -250), ZIndex = 10 })
	autoScale(qp, 620, 0.6, 1)
	qp.Activated:Connect(function()
		self.ctx.fx:play("click")
		self:_call("quickPlay", not self.quickIn)
	end)
	self.quickBtn = qp
	Style.icon(qp, Art.UI.ic.start)
	-- はじめての 人へ：ここを おす しるし（きいろい ふきだしが はねる）
	local hint = new("Frame", { Name = "Hint", Size = UDim2.fromOffset(170, 36), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -14), BackgroundColor3 = YELLOW, Visible = false, ZIndex = 12 }, qp)
	corner(hint, 12)
	stroke(hint, 3)
	local tail = new("Frame", { Name = "Tail", Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, 0), Rotation = 45, BackgroundColor3 = YELLOW, ZIndex = 11 }, hint)
	stroke(tail, 3)
	label(hint, { Size = UDim2.new(1, -12, 1, -8), Position = UDim2.fromOffset(6, 4), Text = "まずは ここ！", TextColor3 = INK, ZIndex = 13 })
	self.quickHint = hint
	task.spawn(function()
		local t = 0
		while qp.Parent do
			t += task.wait(0.03)
			if hint.Visible then
				hint.Position = UDim2.new(0.5, 0, 0, -14 - math.abs(math.sin(t * 4)) * 10)
			end
		end
	end)

	if not TOUCH then
		local help = new("Frame", { Size = UDim2.fromOffset(272, 0), AutomaticSize = Enum.AutomaticSize.Y, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -12), BackgroundColor3 = rgb(25, 15, 40), BackgroundTransparency = 0.2 }, self.gui)
		corner(help, 12)
		stroke(help, 2, rgb(120, 90, 190))
		autoScale(help, 760, 0.6, 1)
		new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, help)
		new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, help)
		-- 1行ずつ「キーの ふだ ＋ せつめい」
		local lines = Lang.t("A / D … 移動\nSpace … ジャンプ（空中でもう1回）\nJ / 左クリック … 攻撃（連打で3段）\n横・上・下をはじいてすぐ J … スマッシュ\nS を押しながら J / K … 下段攻撃（転ばせる）\nA/D を2回押す … ダッシュ（スタミナ）\nK / 右クリック … 必殺（連打で3段）\nW を押しながら … 上わざ／復帰\nS をちょんと … 足場から下りる\nS 長おし … ガード\nL / Q … 奥義（ゲージMAXで）")
		for i, ln in string.split(lines, "\n") do
			local a, b = string.find(ln, " … ", 1, true)
			local key = a and string.sub(ln, 1, a - 1) or ""
			local row = new("Frame", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, LayoutOrder = i }, help)
			local cap = new("Frame", { Size = UDim2.new(0.42, 0, 1, 0), BackgroundColor3 = rgb(70, 54, 112) }, row)
			corner(cap, 6)
			Style.cap(label(cap, { Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2), Text = key, Font = JP2, TextColor3 = YELLOW, TextStrokeTransparency = 1, AutoLocalize = false }), 13)
			Style.cap(label(row, { Size = UDim2.new(0.58, -8, 1, -4), Position = UDim2.new(0.42, 8, 0, 2), Text = b and string.sub(ln, b + 1) or ln, Font = JP2, TextStrokeTransparency = 0.6, TextXAlignment = Enum.TextXAlignment.Left, AutoLocalize = false }), 13)
		end
		self.help = help
	end
end

-- まどを ひらく（ほかの まどは とじる）
function UI:open(win: Frame)
	if self.gacha and self.gacha.root.Visible then
		self.gacha.root.Visible = false
	end
	for _, w in { self.typeWin, self.roomsWin, self.createWin, self.inviteWin, self.kindWin, self.shopWin, self.setWin, self.pet and self.pet.win, self.storyWin, self.raidWin, self.farmWin, self.diaWin, self.dailyWin, self.event and self.event.win, self.guide and self.guide.win, self.mastery and self.mastery.win, self.pass and self.pass.win, self.rankWin, self.news and self.news.win } do
		if w and w ~= win then
			w.Visible = false
		end
	end
	win.Visible = true
	self.title.Visible = false
end

function UI:closeAll()
	if self.avatar then
		self.avatar:close()
	end
	if self.gacha and not self.gacha.busy then
		self.gacha.root.Visible = false
		self.gacha.sub.Visible = false
	end
	for _, w in { self.typeWin, self.roomsWin, self.createWin, self.inviteWin, self.kindWin, self.shopWin, self.setWin, self.pet and self.pet.win, self.tutWin, self.storyWin, self.raidWin, self.farmWin, self.diaWin, self.dailyWin, self.event and self.event.win, self.guide and self.guide.win, self.rankWin, self.week.win, self.admin.win, self.mastery and self.mastery.win, self.pass and self.pass.win, self.offer and self.offer.win, self.news and self.news.win } do
		if w then
			w.Visible = false
		end
	end
end

----------------------------------------------------------------- タイプ
function UI:_buildTypeWindow()
	local win, body = Style.window(self.gui, "変異タイプを選ぶ", 760, 440)
	self.typeWin = win
	-- 研究所の 背景（カードの うしろ）
	local back = image(body, Art.UI.selectBg, { Size = UDim2.new(1, 0, 1, 0), ScaleType = Enum.ScaleType.Crop, ImageTransparency = 0.15, ZIndex = 41 })
	corner(back, 12)
	stroke(back, 3)
	local sf = new("ScrollingFrame", {
		Size = UDim2.new(1, -16, 1, -12),
		Position = UDim2.fromOffset(8, 6),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollingDirection = Enum.ScrollingDirection.X,
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = YELLOW,
		ZIndex = 42,
	}, body)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 14), HorizontalAlignment = Enum.HorizontalAlignment.Left, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, sf)
	new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, sf)
	self.jobCards = {}
	for i, j in JobConfig.List do
		self.jobCards[j.Id] = self:_typeCard(sf, j, i)
	end
	-- ひらいて いる あいだ アバターを ゆらゆら まわす
	win:GetPropertyChangedSignal("Visible"):Connect(function()
		if win.Visible then
			self:_refreshAvatars()
			if not self.spinConn then
				self.spinConn = RunService.RenderStepped:Connect(function()
					local t = os.clock()
					for _, c in self.jobCards do
						local m = c.model
						if m and m.PrimaryPart then
							local yaw = math.rad(180 + math.sin(t * 1.2 + c.phase) * 28)
							m:PivotTo(CFrame.new(0, 0, 0) * CFrame.Angles(0, yaw, 0))
						end
					end
				end)
			end
		elseif self.spinConn then
			self.spinConn:Disconnect()
			self.spinConn = nil
		end
	end)
end

-- タイプ 1つぶんの カード（アバターの 3D ＋ 名前の 帯 ＋ わざ）
function UI:_typeCard(parent: Instance, j: any, order: number): any
	local Z = 43
	local c = new("TextButton", { Size = UDim2.fromOffset(226, 356), BackgroundColor3 = rgb(22, 12, 36), Text = "", LayoutOrder = order, AutoButtonColor = false, ZIndex = Z }, parent)
	corner(c, 14)
	local st = stroke(c, 4)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(j.Color:Lerp(Color3.new(0, 0, 0), 0.25), rgb(20, 10, 32)), Transparency = NumberSequence.new(0.05, 0) }, c)
	-- アバター
	local vp = new("ViewportFrame", {
		Size = UDim2.new(1, -12, 0, 196),
		Position = UDim2.fromOffset(6, 6),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(170, 170, 190),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-0.4, -1, -0.6),
		ZIndex = Z,
	}, c)
	local cam = new("Camera", { FieldOfView = 32 }, vp)
	vp.CurrentCamera = cam
	-- キャラの イラスト（うしろ）。アバターは 右下に 小さく 重ねる
	local artImg = nil
	if Art.Char[j.Id] then
		artImg = image(c, Art.Char[j.Id], { Size = UDim2.new(1, 8, 0, 200), Position = UDim2.fromOffset(-4, -6), ScaleType = Enum.ScaleType.Fit, ZIndex = Z })
		vp.Size = UDim2.fromOffset(110, 120)
		vp.Position = UDim2.new(1, -112, 0, 68)
		vp.ZIndex = Z + 1
		local tag = label(c, { Size = UDim2.fromOffset(96, 18), Position = UDim2.new(1, -104, 0, 166), Text = "あなた", Font = JP2, TextColor3 = YELLOW, ZIndex = Z + 1 })
		tag.TextStrokeTransparency = 0.2
	end
	self.jobArt = self.jobArt or {}
	self.jobArt[j.Id] = artImg
	-- タイプの アイコン（左上）
	image(c, Art.Type[j.Id] or "", { Size = UDim2.fromOffset(56, 56), Position = UDim2.fromOffset(-8, -10), ZIndex = Z + 2, Rotation = -8 })
	-- 名前の 帯
	local plateImg = Art.UI.plate[j.Id]
	local plate = image(c, plateImg or Art.UI.btn.grey, { Size = plateImg and UDim2.new(1, 36, 0, 64) or UDim2.new(1, 14, 0, 52), Position = plateImg and UDim2.fromOffset(-18, 175) or UDim2.fromOffset(-7, 182), ScaleType = Enum.ScaleType.Stretch, ZIndex = Z + 1 })
	if not plateImg then
		plate.ImageColor3 = j.Color:Lerp(Color3.new(1, 1, 1), 0.35)
	end
	local nm = label(plate, { Size = UDim2.new(plateImg and 0.56 or 0.8, 0, plateImg and 0.62 or 0.7, 0), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, plateImg and 0.51 or 0.48), Text = j.Name, TextStrokeTransparency = 1, ZIndex = Z + 2 })
	new("UIStroke", { Thickness = 3, Color = INK }, nm)
	Style.cap(label(c, { Size = UDim2.new(1, -16, 0, 50), Position = UDim2.fromOffset(8, 235), Text = j.Desc, Font = JP2, TextStrokeTransparency = 0.5, TextWrapped = true, ZIndex = Z }), 14)
	-- 弱こうげきの スタイル（名前の 帯の 上に ななめの タグ）
	local sty = j.Style and JobConfig.Styles[j.Style]
	if sty then
		local tg = new("Frame", { Name = "Style", Size = UDim2.fromOffset(104, 26), Position = UDim2.fromOffset(4, 154), BackgroundColor3 = sty.Color, Rotation = -5, ZIndex = Z + 3 }, c)
		corner(tg, 8)
		stroke(tg, 2.5)
		local hi = new("Frame", { Size = UDim2.new(1, -6, 0.42, 0), Position = UDim2.fromOffset(3, 2), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.7, BorderSizePixel = 0, ZIndex = Z + 3 }, tg)
		corner(hi, 6)
		label(tg, { Name = "Txt", Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2), Text = sty.Name, ZIndex = Z + 4 })
	end
	local ult = j.Moves.ult
	local ub = new("Frame", { Size = UDim2.new(1, -16, 0, 28), Position = UDim2.fromOffset(8, 288), BackgroundColor3 = INK, BackgroundTransparency = 0.25, ZIndex = Z }, c)
	corner(ub, 8)
	Style.cap(label(ub, { Size = UDim2.new(1, -10, 1, -6), Position = UDim2.fromOffset(5, 3), Text = Lang.f("奥義  %s", ult and ult.Name or ""), TextColor3 = YELLOW, ZIndex = Z }), 15)
	-- えらんでる しるし
	local sel = label(c, { Size = UDim2.new(1, -16, 0, 34), Position = UDim2.new(0, 8, 1, -39), Text = "変身する", BackgroundTransparency = 0, BackgroundColor3 = rgb(40, 150, 70), ZIndex = Z + 1 })
	corner(sel, 10)
	new("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }, sel)
	Style.cap(sel, 17)
	local stamp = label(c, { Size = UDim2.fromOffset(120, 34), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 42), Text = "SELECTED", Font = EN, TextColor3 = YELLOW, Rotation = 8, Visible = false, ZIndex = Z + 3 })
	-- まだ つかえない タイプ（シルエット ＋ かいほう じょうけん）
	local lock = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10, 5, 20), BackgroundTransparency = 0.35, Visible = false, ZIndex = Z + 4 }, c)
	corner(lock, 14)
	local lt = label(lock, { Size = UDim2.new(1, -20, 0, 54), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Text = "LOCKED", Font = EN, TextColor3 = rgb(200, 190, 220), Rotation = -6, ZIndex = Z + 5 })
	label(lock, { Size = UDim2.new(1, -20, 0, 50), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.36, 34), Text = j.Unlock or "", Font = JP2, TextWrapped = true, TextColor3 = YELLOW, ZIndex = Z + 5 })
	if j.Gacha and Art.Char[j.Id] then
		image(lock, Art.Char[j.Id], { Size = UDim2.new(1, 0, 0, 230), Position = UDim2.fromOffset(0, -6), ScaleType = Enum.ScaleType.Fit, ZIndex = Z + 4, ImageTransparency = 0.15 })
		local gt = new("Frame", { Size = UDim2.new(1, -24, 0, 40), Position = UDim2.new(0, 12, 1, -52), BackgroundColor3 = rgb(255, 200, 40), ZIndex = Z + 6 }, lock)
		corner(gt, 10)
		stroke(gt, 3)
		label(gt, { Size = UDim2.new(1, -8, 1, -6), Position = UDim2.fromOffset(4, 3), Text = "★5ガチャで出る！ ▶", ZIndex = Z + 7 })
	end
	-- 熟練度（おすと くわしく）
	local ms = new("TextButton", { Name = "Mastery", Size = UDim2.fromOffset(82, 32), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), BackgroundColor3 = rgb(40, 24, 66), AutoButtonColor = true, Text = "", ZIndex = Z + 8 }, c)
	corner(ms, 10)
	stroke(ms, 2.5, YELLOW)
	image(ms, Art.UI.ic.medal, { Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(3, 2), ZIndex = Z + 9 })
	local mt = label(ms, { Size = UDim2.new(1, -36, 1, -8), Position = UDim2.fromOffset(32, 4), Text = "Lv.1", AutoLocalize = false, Font = EN, TextColor3 = YELLOW, ZIndex = Z + 9 })
	ms.Activated:Connect(function()
		self.ctx.fx:play("click")
		self.mastery:open(j.Id)
	end)
	-- ノーマル → 進化 → 限定 の 切りかえ（ひとつも なければ お店へ）
	local evoBtn = nil
	if Mutation.hasEvo(j.Id) then
		sel.Size = UDim2.new(0.5, -12, 0, 34)
		evoBtn = Style.roundButton(c, "", PURPLE, { Size = UDim2.new(0.5, -12, 0, 34), Position = UDim2.new(0.5, 4, 1, -39), ZIndex = Z + 1 })
		evoBtn.Activated:Connect(function()
			self.ctx.fx:play("click")
			local p = self.ctx.state.profile or {}
			local ways = EvoConfig.looks(p, j.Id)
			if #ways == 1 then
				self:openAvatar(j.Id)
				return
			end
			local now = table.find(ways, EvoConfig.using(p, j.Id)) or 1
			local nx = ways[now % #ways + 1]
			if nx then
				self:_call("equipEvo", nx == true and j.Id or nx, true)
			else
				self:_call("equipEvo", ways[now] == true and j.Id or ways[now], false)
			end
		end)
	end
	local card = { mastery = mt, evoBtn = evoBtn, btn = c, stroke = st, color = j.Color, vp = vp, cam = cam, model = nil, sel = sel, stamp = stamp, phase = order * 1.7, id = j.Id, art = artImg, lock = lock, locked = false, lockText = lt }
	c.Activated:Connect(function()
		if card.locked and j.Soon then
			self.ctx.fx:play("click", 0.7)
			self:notice(Lang.t(j.Unlock or ""), Art.UI.ic.lock)
			return
		end
		if card.locked and j.Gacha then
			self.ctx.fx:play("click")
			self.typeWin.Visible = false
			self:openGacha(j.Id)
			return
		end
		if card.locked then
			self.ctx.fx:play("click", 0.7)
			self:notice(Lang.f("%s で解放！", j.Unlock or "まだ使えない"), Art.UI.ic.warn)
			return
		end
		self.ctx.fx:play("click")
		-- ぽんと はねる
		local sc = c:FindFirstChildOfClass("UIScale") or new("UIScale", {}, c)
		sc.Scale = 0.94
		TweenService:Create(sc, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		self:_call("selectJob", j.Id)
	end)
	return card
end

-- じぶんの アバターを コピーして、それぞれの 変異を つける
function UI:_refreshAvatars()
	local char = player.Character
	if not char then
		return
	end
	for id, c in self.jobCards do
		if c.model then
			c.model:Destroy()
			c.model = nil
		end
		local ok, m = pcall(function()
			local was = char.Archivable
			char.Archivable = true
			local cl = char:Clone()
			char.Archivable = was
			return cl
		end)
		if ok and m then
			for _, d in m:GetDescendants() do
				if d:IsA("LuaSourceContainer") or d:IsA("Highlight") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Sound") or d:IsA("Attachment") and d.Name == "HA_Aura" then
					d:Destroy()
				elseif d:IsA("BasePart") then
					d.Anchored = true
				end
			end
			local hum = m:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			end
			local ep = self.ctx.state.profile or {}
			pcall(Mutation.apply, m, id, nil, nil, EvoConfig.using(ep, id))
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
				end
			end
			m.PrimaryPart = m:FindFirstChild("HumanoidRootPart") :: BasePart?
			if m.PrimaryPart then
				m:PivotTo(CFrame.Angles(0, math.rad(180), 0))
				local _, size = m:GetBoundingBox()
				local h = math.clamp(size.Y, 4, 6.4)
				local dist = h * 1.75 + 2
				c.cam.CFrame = CFrame.lookAt(Vector3.new(0, h * 0.06, dist), Vector3.new(0, 0, 0))
			end
			m.Parent = c.vp:FindFirstChildOfClass("WorldModel") or new("WorldModel", {}, c.vp) -- 重ね着の 服も 体に あわせて 描かれる
			c.model = m
		end
	end
end

-- 進化アバターを 買った・切りかえた
function UI:refreshEvo()
	local p = self.ctx.state.profile or {}
	for id, c in self.jobCards do
		local b = c.evoBtn
		if b then
			local on = EvoConfig.using(p, id)
			local sk: any = EvoConfig.skin(on)
			b.Text = sk and sk.Short or on and "進化中" or #EvoConfig.looks(p, id) > 1 and "ノーマル" or "進化を見る"
			b.BackgroundColor3 = sk and rgb(60, 120, 220) or on and rgb(255, 170, 30) or PURPLE
			-- 進化・スキンを つけて いる あいだは イラストも その 姿
			local pic = (self.jobArt or {})[id]
			if pic then
				pic.Image = Art.look(id, on)
			end
		end
	end
	if self.typeWin.Visible then
		self:_refreshAvatars()
	end
	self.avatar:refresh()
end

-- もっている タイプ（ほかは ロック）
function UI:setOwnedJobs(owned: { [string]: boolean })
	local prev = self.ownedSnap
	self.ownedSnap = table.clone(owned)
	self.ownedJobs = owned
	-- ガチャの 目玉キャラを もっていれば その 章が ふえる
	for cid, t in self.storyTabs or {} do
		if t.gacha then
			t.btn.Visible = owned[cid] == true
			if prev and owned[cid] and not prev[cid] then
				local jc = JobConfig.get(cid)
				task.delay(1.5, function()
					self:notice(Lang.f("ストーリーに「%s編」が追加！", jc and jc.Name or cid), Art.UI.ic.story)
				end)
			end
		end
	end
	for jid, c in self.jobCards do
		local locked = owned[jid] ~= true
		c.locked = locked
		c.lock.Visible = locked
		c.vp.ImageColor3 = locked and rgb(25, 20, 40) or Color3.new(1, 1, 1)
		if c.art then
			c.art.ImageColor3 = locked and rgb(25, 20, 40) or Color3.new(1, 1, 1)
		end
	end
end

function UI:setJob(id: string)
	for jid, c in self.jobCards do
		local on = jid == id
		Style.mark(c.btn, on, 60, 8)
		c.stamp.Visible = on
		c.sel.Text = on and "今のタイプ" or "変身する"
		c.sel.BackgroundColor3 = on and rgb(58, 48, 78) or rgb(40, 150, 70)
		c.sel.TextColor3 = on and YELLOW or Color3.new(1, 1, 1)
	end
	local img = self.menuType:FindFirstChild("Icon") :: ImageLabel?
	if img then
		img.Image = Art.Type[id] or ""
	end
end

----------------------------------------------------------------- へや
local STATE_TEXT = { Empty = "空き", Recruiting = "募集中", InMatch = "対戦中" }
local STATE_COLOR = { Empty = GREY, Recruiting = GREEN, InMatch = RED }

function UI:_buildRoomWindows()
	local win, body = Style.window(self.gui, "部屋を選ぶ", 640, 452, Art.UI.ic.door)
	self.roomsWin = win
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, body)
	-- 友だちを よぶ（いっしょに 遊ぶと コイン +25%）
	local inv = button(body, "友だちを招待（いっしょに遊ぶとコイン+25%）", rgb(40, 140, 220), { Size = UDim2.new(1, 0, 0, 50), LayoutOrder = 999 })
	Style.icon(inv, Art.UI.ic.gift)
	inv.Activated:Connect(function()
		self.ctx.fx:play("click")
		self:_call("invite")
	end)
	self.inviteBtn = inv
	self.roomRows = {}
	for i = 1, GameConfig.Rooms.Count do
		local r = new("Frame", { Size = UDim2.new(1, 0, 0, 68), BackgroundColor3 = Style.ROW, LayoutOrder = i }, body)
		corner(r, 12)
		local st = stroke(r, 2)
		label(r, { Size = UDim2.fromOffset(66, 26), Position = UDim2.fromOffset(10, 21), Text = "ROOM " .. i, Font = EN, TextColor3 = YELLOW })
		local badge = new("Frame", { Size = UDim2.fromOffset(110, 26), Position = UDim2.fromOffset(86, 8), BackgroundColor3 = GREY }, r)
		corner(badge, 8)
		local bt = label(badge, { Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2), Text = "空き" })
		local info = label(r, { Size = UDim2.new(1, -250, 0, 24), Position = UDim2.fromOffset(86, 38), Text = "", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left })
		local count = label(r, { Size = UDim2.fromOffset(56, 28), Position = UDim2.fromOffset(204, 7), Text = "", Font = EN, TextXAlignment = Enum.TextXAlignment.Left })
		local host = label(r, { Size = UDim2.new(1, -440, 0, 24), Position = UDim2.fromOffset(272, 9), Text = "", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, Visible = false })
		local b = button(r, "作る", PURPLE, { Size = UDim2.fromOffset(140, 50), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0) })
		b.Activated:Connect(function()
			self.ctx.fx:play("click")
			local info = self.rooms[i]
			if not info or info.state == "Empty" then
				self:openCreate(i)
			elseif info.state == "Recruiting" then
				self:_call("roomJoin", i)
			end
		end)
		self.roomRows[i] = { frame = r, stroke = st, badge = badge, badgeText = bt, info = info, count = count, host = host, btn = b }
	end

	-- つくる まど
	local cw, cb = Style.window(self.gui, "部屋を作る", 640, 614)
	self.createWin = cw
	self.createOpt = { stage = "random", mode = "multi", max = 4, tmax = 4, bots = true, items = true, hazards = true, invite = {} }
	local function section(y: number, text: string)
		label(cb, { Size = UDim2.fromOffset(140, 30), Position = UDim2.fromOffset(4, y + 10), Text = text, TextXAlignment = Enum.TextXAlignment.Left })
	end
	local function choices(y: number, opts: { { any } }, key: string, onPick: (() -> ())?, x: number?, width: number?)
		local btns = {}
		local holder = new("Frame", { Size = UDim2.new(1, -150, 0, 50), Position = UDim2.fromOffset(x or 148, y), BackgroundTransparency = 1 }, cb)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, holder)
		local function refresh()
			for _, bb in btns do
				local on = self.createOpt[key] == bb.value
				bb.btn.BackgroundColor3 = on and PURPLE or GREY
				bb.btn.TextColor3 = on and YELLOW or rgb(200, 200, 215)
			end
		end
		for oi, o in opts do
			local w = math.min(225, math.floor(((width or 456) - 6 * (#opts - 1)) / #opts))
			local b = button(holder, o[2], GREY, { Size = UDim2.fromOffset(w, 48), LayoutOrder = oi })
			table.insert(btns, { btn = b, value = o[1] })
			b.Activated:Connect(function()
				self.ctx.fx:play("click")
				self.createOpt[key] = o[1]
				refresh()
				if onPick then
					onPick()
				end
			end)
		end
		refresh()
		return refresh, holder
	end
	self.createRefresh = {}
	-- ステージ：絵の カードから えらぶ（横に スクロール）
	section(0, "ステージ")
	self.stageCards = {}
	local pick = label(cb, { Size = UDim2.fromOffset(138, 30), Position = UDim2.fromOffset(4, 46), Text = "", Font = JP2, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Left })
	local strip = new("ScrollingFrame", { Size = UDim2.new(1, -150, 0, 188), Position = UDim2.fromOffset(148, 0), BackgroundColor3 = Style.INK, BackgroundTransparency = 0.5, BorderSizePixel = 0, ScrollBarThickness = 8, ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(), ZIndex = 42 }, cb)
	corner(strip, 10)
	new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, strip)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(128, 80), CellPadding = UDim2.fromOffset(6, 6), FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder }, strip)
	local function stageRefresh()
		for id, c in self.stageCards do
			local on = self.createOpt.stage == id
			Style.mark(c.btn, on, 32, 5)
			c.check.Visible = on
			if on then
				pick.Text = Lang.t(c.name)
			end
		end
	end
	local function card(order: number, id: string, name: string, art: string?, col: Color3, face: string?)
		local b = new("ImageButton", { BackgroundColor3 = col, AutoButtonColor = false, Image = art or "", ScaleType = Enum.ScaleType.Crop, LayoutOrder = order, ZIndex = 43 }, strip)
		corner(b, 8)
		local sk = stroke(b, 2, INK)
		if not art then
			new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(90, 80, 120)) }, b)
		end
		if face then
			image(b, face, { Size = UDim2.fromOffset(56, 56), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), ZIndex = 44 })
		end
		local band = new("Frame", { Size = UDim2.new(1, 0, 0, 24), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 45 }, b)
		corner(band, 8)
		label(band, { Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2), Text = name, ZIndex = 46 })
		local ck = image(b, Art.UI.ic.check, { Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 3), Visible = false, ZIndex = 47 })
		self.stageCards[id] = { btn = b, stroke = sk, check = ck, name = name }
		b.Activated:Connect(function()
			self.ctx.fx:play("click")
			self.createOpt.stage = id
			stageRefresh()
		end)
	end
	card(0, "random", "ランダム", nil, PURPLE, Art.UI.ic.vs)
	for i, st in StageConfig.List do
		local jc = st.Job and JobConfig.get(st.Job)
		local bg = (Art.Bg :: any)[st.Theme]
		local face = not bg and (st.Job and Art.Type[st.Job] or (Art.SkinFace :: any)[st.Id]) or nil
		card(i > 3 and not st.Job and 1 or i + 1, st.Id, st.Name, bg, jc and jc.Color or GREY, face)
	end
	stageRefresh()
	table.insert(self.createRefresh, stageRefresh)
	-- 先に 遊び方を えらぶ → それに あう 人数だけ 出す
	section(192, "対戦の種類")
	section(244, "人数")
	local numMulti, rowMulti = choices(244, { { 2, "2人" }, { 3, "3人" }, { 4, "4人" } }, "max")
	local numTeam, rowTeam = choices(244, { { 4, "2対2" } }, "tmax")
	local numGiant, rowGiant = choices(244, { { 4, "1対3" } }, "tmax")
	label(rowGiant, { Size = UDim2.fromOffset(220, 48), Text = "巨大の役は1試合ごとに交代", Font = JP2, TextColor3 = rgb(200, 190, 225), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, LayoutOrder = 9 })
	-- 今日のルール：左に 人数、右に きょうの ルール
	local numTwist, rowTwist = choices(244, { { 2, "2人" }, { 3, "3人" }, { 4, "4人" } }, "max", nil, nil, 216)
	do
		local tw = new("Frame", { Size = UDim2.fromOffset(236, 48), BackgroundTransparency = 1, LayoutOrder = 9 }, rowTwist)
		self.twistName = label(tw, { Size = UDim2.new(1, 0, 0, 25), Text = "", AutoLocalize = false, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Left })
		self.twistDesc = label(tw, { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 27), Text = "", AutoLocalize = false, Font = JP2, TextColor3 = rgb(215, 205, 235), TextXAlignment = Enum.TextXAlignment.Left })
	end
	self.createSizes = { multi = rowMulti, team = rowTeam, giant = rowGiant, twist = rowTwist }
	local function showSizes(pop: boolean?)
		local tw = TwistConfig.today(os.time())
		self.twistName.Text, self.twistDesc.Text = Lang.t(tw.Name), Lang.t(tw.Desc)
		for mode, row in self.createSizes do
			local on = self.createOpt.mode == mode
			if pop and on and not row.Visible then
				local sc = row:FindFirstChildOfClass("UIScale") or new("UIScale", {}, row)
				sc.Scale = 0.7
				TweenService:Create(sc, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end
			row.Visible = on
		end
	end
	local modes = choices(192, { { "multi", "マルチ戦" }, { "team", "チーム戦" }, { "giant", "巨大戦" }, { "twist", "日替わり" } }, "mode", function()
		showSizes(true)
	end)
	for _, fn in { modes, numTwist, numMulti, numTeam, numGiant, showSizes } do
		table.insert(self.createRefresh, fn)
	end
	showSizes()
	section(296, "空いた席")
	table.insert(self.createRefresh, (choices(296, { { true, "NPCでうめる" }, { false, "人だけ" } }, "bots")))
	section(348, "アイテム")
	table.insert(self.createRefresh, (choices(348, { { true, "あり" }, { false, "なし" } }, "items", nil, nil, 176)))
	label(cb, { Size = UDim2.fromOffset(84, 30), Position = UDim2.fromOffset(334, 358), Text = "仕掛け", TextXAlignment = Enum.TextXAlignment.Center })
	table.insert(self.createRefresh, (choices(348, { { true, "あり" }, { false, "なし" } }, "hazards", nil, 426, 176)))
	-- いっしょに よぶ 人（この サーバーに いる 人）
	section(408, "招待する人")
	local ps = new("ScrollingFrame", { Size = UDim2.new(1, -150, 0, 62), Position = UDim2.fromOffset(148, 404), BackgroundColor3 = Style.INK, BackgroundTransparency = 0.5, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(), ZIndex = 42 }, cb)
	corner(ps, 10)
	new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 5), PaddingRight = UDim.new(0, 6) }, ps)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, ps)
	self.createPeople = ps
	self.createNoOne = label(cb, { Size = UDim2.new(1, -170, 0, 30), Position = UDim2.fromOffset(158, 418), Text = "今は、よべる人がいないよ", Font = JP2, TextColor3 = rgb(200, 190, 225), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
	local go = button(cb, "この部屋を作る", GREEN, { Size = UDim2.fromOffset(320, 58), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2) })
	Style.icon(go, Art.UI.ic.check)
	go.Activated:Connect(function()
		self.ctx.fx:play("click")
		local o = self.createOpt
		local inv = {}
		for id, on in o.invite do
			if on then
				table.insert(inv, id)
			end
		end
		self:_call("roomCreate", self.createRoomId or 1, o.stage, if o.mode == "multi" or o.mode == "twist" then o.max else o.tmax, o.bots, inv, nil, o.mode == "team", o.items, o.mode == "giant", o.hazards, o.mode == "twist")
	end)
	self:_buildInvite()
	self:_buildKindRooms()
end

twistName = function(id: string): string
	local tw = TwistConfig.get(id)
	return tw and tw.Name or "日替わり"
end

local FACE = "rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48"
local PEOPLE_STATE = {
	free = { "ロビー", GREEN },
	room = { "別の部屋", rgb(40, 140, 220) },
	match = { "試合中", RED },
	loading = { "読みこみ中", GREY },
	here = { "入室ずみ", PURPLE },
	practice = { "練習中", rgb(30, 130, 170) },
}

-- 作る まどの「招待する人」を ならべなおす
function UI:_refreshCreatePeople(list: { any })
	local ps = self.createPeople
	for _, c in ps:GetChildren() do
		if c:IsA("GuiButton") then
			c:Destroy()
		end
	end
	local sel = self.createOpt.invite
	table.clear(sel)
	local n = 0
	for i, p in list do
		if p.state == "free" or p.state == "room" then
			n += 1
			local b = new("TextButton", { Size = UDim2.fromOffset(150, 44), BackgroundColor3 = Style.ROW, AutoButtonColor = false, Text = "", LayoutOrder = i, ZIndex = 43 }, ps)
			corner(b, 10)
			local sk = stroke(b, 2, INK)
			local fc = image(b, p.id > 0 and FACE:format(p.id) or "", { Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(4, 4), ZIndex = 44 })
			corner(fc, 18)
			label(b, { Size = UDim2.new(1, -72, 0, 26), Position = UDim2.fromOffset(44, 9), Text = p.name, Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44 })
			local ck = image(b, Art.UI.ic.check, { Size = UDim2.fromOffset(24, 24), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -3, 0.5, 0), Visible = false, ZIndex = 45 })
			b.Activated:Connect(function()
				self.ctx.fx:play("click")
				sel[p.id] = not sel[p.id] or nil
				ck.Visible = sel[p.id] == true
				sk.Color = sel[p.id] and YELLOW or INK
				b.BackgroundColor3 = sel[p.id] and PURPLE or Style.ROW
			end)
		end
	end
	self.createNoOne.Visible = n == 0
end

-- へやに 入ってから よぶ まど ＋ よばれた ときの お知らせ
function UI:_buildInvite()
	local win, body = Style.window(self.gui, "招待する", 520, 400, Art.UI.ic.gift)
	self.inviteWin = win
	local list = new("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -62), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 42 }, body)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	self.inviteList = list
	self.inviteNone = label(body, { Size = UDim2.new(1, -40, 0, 60), Position = UDim2.fromOffset(20, 80), Text = "このサーバーには、ほかの人がいないよ", Font = JP2, TextWrapped = true, TextColor3 = rgb(210, 200, 240), ZIndex = 43 })
	local out = button(body, "ゲームの外の友だちを招待", rgb(40, 140, 220), { Size = UDim2.new(1, 0, 0, 50), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1) })
	Style.icon(out, Art.UI.ic.gift)
	out.Activated:Connect(function()
		self.ctx.fx:play("click")
		self:_call("invite")
	end)
	-- よばれた：画面の 上から 出る カード（20びょうで きえる）
	local c = new("Frame", { Name = "Invited", Size = UDim2.fromOffset(440, 132), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, self.top + 74), BackgroundColor3 = Style.PANEL, Visible = false, ZIndex = 70 }, self.gui)
	corner(c, 16)
	stroke(c, 4, YELLOW)
	Style.autoScale(c, 620, 0.55, 1.1)
	local fc = image(c, "", { Size = UDim2.fromOffset(60, 60), Position = UDim2.fromOffset(12, 10), BackgroundTransparency = 0, BackgroundColor3 = rgb(40, 30, 60), ZIndex = 71 })
	corner(fc, 30)
	local t1 = label(c, { Size = UDim2.new(1, -96, 0, 30), Position = UDim2.fromOffset(84, 10), Text = "", TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 71 })
	local t2 = label(c, { Size = UDim2.new(1, -96, 0, 24), Position = UDim2.fromOffset(84, 44), Text = "", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 71 })
	local yes = button(c, "入る", GREEN, { Size = UDim2.new(0.6, -18, 0, 44), Position = UDim2.new(0, 12, 1, -54), ZIndex = 71 })
	Style.icon(yes, Art.UI.ic.check)
	local no = button(c, "今はやめる", GREY, { Size = UDim2.new(0.4, -18, 0, 44), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 1, -54), ZIndex = 71 })
	local bar = new("Frame", { Size = UDim2.new(1, -24, 0, 4), Position = UDim2.new(0, 12, 1, -7), BackgroundColor3 = YELLOW, BorderSizePixel = 0, ZIndex = 72 }, c)
	self.invited = { root = c, face = fc, t1 = t1, t2 = t2, bar = bar, room = 0 }
	yes.Activated:Connect(function()
		self.ctx.fx:play("click")
		c.Visible = false
		self:_call("roomJoin", self.invited.room)
	end)
	no.Activated:Connect(function()
		self.ctx.fx:play("click")
		c.Visible = false
	end)
end

function UI:showInvite(info: any)
	local v = self.invited
	if not v or (self.mode ~= "lobby" and not self.practice.on) then
		return
	end
	v.room = info.roomId
	v.face.Image = (typeof(info.fromId) == "number" and info.fromId > 0) and FACE:format(info.fromId) or ""
	v.t1.Text = Lang.f("%s から招待！", tostring(info.fromName))
	v.t2.Text = ("%s ・ %s ・ %d/%d"):format("ROOM " .. tostring(info.index), Lang.t(tostring(info.stageName)), info.count or 1, info.max or 4)
	v.root.Visible = true
	v.bar.Size = UDim2.new(1, -24, 0, 4)
	game:GetService("TweenService"):Create(v.bar, TweenInfo.new(20, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 4) }):Play()
	local token = {}
	v.token = token
	task.delay(20, function()
		if v.token == token then
			v.root.Visible = false
		end
	end)
end

function UI:openInvite(list: { any }?)
	self:open(self.inviteWin)
	local people: { any } = list or self:_call("roomPeople") or {}
	for _, c in self.inviteList:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	self.inviteNone.Visible = #people == 0
	for i, p in people do
		local r = new("Frame", { Size = UDim2.new(1, -10, 0, 54), BackgroundColor3 = Style.ROW, LayoutOrder = i, ZIndex = 42 }, self.inviteList)
		corner(r, 10)
		stroke(r, 2)
		local fc = image(r, p.id > 0 and FACE:format(p.id) or "", { Size = UDim2.fromOffset(42, 42), Position = UDim2.fromOffset(6, 6), ZIndex = 43 })
		corner(fc, 21)
		label(r, { Size = UDim2.new(1, -300, 0, 28), Position = UDim2.fromOffset(56, 13), Text = p.name, Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
		local sd = PEOPLE_STATE[p.state] or PEOPLE_STATE.loading
		local chip = new("Frame", { Size = UDim2.fromOffset(100, 28), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -132, 0.5, 0), BackgroundColor3 = sd[2], ZIndex = 43 }, r)
		corner(chip, 14)
		label(chip, { Size = UDim2.new(1, -8, 1, -6), Position = UDim2.fromOffset(4, 3), Text = sd[1], ZIndex = 44 })
		if p.state == "free" or p.state == "room" then
			local b = button(r, "招待", GREEN, { Size = UDim2.fromOffset(112, 42), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), ZIndex = 43 })
			b.Activated:Connect(function()
				self.ctx.fx:play("click")
				if b.Text == Lang.t("招待") and self:_call("roomInvite", p.id) then
					b.Text = "送った！"
					b.BackgroundColor3 = GREY
				end
			end)
		end
	end
end

-- レイド・スライム・ラッシュの へや（作る → 入る → 準備OK → 親がスタート）
local KIND_STYLE = {
	raid = { title = "レイドの部屋", color = rgb(190, 30, 55), note = "4人まで（足りない分はNPC）" },
	farm = { title = "スライム・ラッシュの部屋", color = rgb(140, 60, 230), note = "4人まで（1人でもOK）" },
}

-- むずかしさの 3つの ボタン（ノーマル・ハード・ベリーハード）。set(d) で えらんだ 見た目に
function UI:_diffBar(parent: Instance, props: any, z: number, onPick: (number) -> ()): any
	local bar = new("Frame", props, parent)
	bar.BackgroundTransparency = 1
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, bar)
	local btns = {}
	for i, d in DiffConfig.List do
		local b = new("TextButton", { Size = UDim2.new(i == 3 and 0.42 or 0.29, -6, 1, 0), BackgroundColor3 = rgb(40, 32, 56), Text = "", AutoButtonColor = true, LayoutOrder = i, ZIndex = z }, bar)
		corner(b, 10)
		local st = stroke(b, 2)
		-- 盾の 絵で つよさを 見せる（爪あと 1〜3本）
		local pic = image(b, Art.UI.part.diff[i], { Size = UDim2.new(0, 42, 1, 8), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), ScaleType = Enum.ScaleType.Fit, ZIndex = z + 1 })
		local t = label(b, { Size = UDim2.new(1, -50, 1, -10), Position = UDim2.fromOffset(43, 5), Text = d.Name, Font = JP2, ZIndex = z + 1 })
		b.Activated:Connect(function()
			self.ctx.fx:play("click")
			onPick(i)
		end)
		btns[i] = { btn = b, stroke = st, text = t, pic = pic, color = d.Color }
	end
	local out = { root = bar, btns = btns }
	function out.set(d: number)
		for i, b in btns do
			local on = i == d
			b.btn.BackgroundColor3 = on and b.color:Lerp(Color3.new(0, 0, 0), 0.25) or rgb(40, 32, 56)
			b.stroke.Color = on and YELLOW or INK
			b.stroke.Thickness = on and 3 or 2
			b.text.TextColor3 = on and Color3.new(1, 1, 1) or rgb(185, 178, 205)
			b.pic.ImageColor3 = on and Color3.new(1, 1, 1) or rgb(150, 145, 165)
		end
	end
	return out
end

-- 「ハード」などの ことば（ノーマルは なにも 出さない）
local function diffTag(d: any): string
	local id = DiffConfig.id(d)
	return id > 1 and (" ・ " .. Lang.t(DiffConfig.get(id).Name)) or ""
end

function UI:_buildKindRooms()
	local win, body = Style.window(self.gui, "レイドの部屋", 640, 470, Art.UI.ic.door)
	self.kindWin = win
	self.kindShown = "raid"
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, body)
	self.kindHint = label(body, { Size = UDim2.new(1, 0, 0, 24), LayoutOrder = -1, Text = "部屋を作って、友だちが「準備OK」したら親がスタート！", Font = JP2, TextColor3 = rgb(210, 200, 240) })
	self.kindDiff = 1
	self.kindDiffBar = self:_diffBar(body, { Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 0 }, 42, function(d)
		self.kindDiff = d
		self.kindDiffBar.set(d)
		self:_refreshKindRows()
	end)
	self.kindDiffBar.set(1)
	self.kindRows = {}
	local n = math.max(GameConfig.Rooms.Raid, GameConfig.Rooms.Farm)
	for i = 1, n do
		local r = new("Frame", { Size = UDim2.new(1, 0, 0, 68), BackgroundColor3 = Style.ROW, LayoutOrder = i }, body)
		corner(r, 12)
		local st = stroke(r, 2)
		local nm = label(r, { Size = UDim2.fromOffset(66, 26), Position = UDim2.fromOffset(10, 21), Text = "ROOM " .. i, Font = EN, TextColor3 = YELLOW })
		local badge = new("Frame", { Size = UDim2.fromOffset(110, 26), Position = UDim2.fromOffset(86, 8), BackgroundColor3 = GREY }, r)
		corner(badge, 8)
		local bt = label(badge, { Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2), Text = "空き" })
		local info = label(r, { Size = UDim2.new(1, -250, 0, 24), Position = UDim2.fromOffset(86, 38), Text = "", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left })
		local count = label(r, { Size = UDim2.fromOffset(56, 28), Position = UDim2.fromOffset(204, 7), Text = "", Font = EN, TextXAlignment = Enum.TextXAlignment.Left })
		local host = label(r, { Size = UDim2.new(1, -440, 0, 24), Position = UDim2.fromOffset(272, 9), Text = "", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, Visible = false })
		local b = button(r, "作る", PURPLE, { Size = UDim2.fromOffset(140, 50), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0) })
		b.Activated:Connect(function()
			self.ctx.fx:play("click")
			local id = GameConfig.roomFirst(self.kindShown) + i - 1
			local ri = self.rooms and self.rooms[id]
			if not ri or ri.state == "Empty" then
				-- ルールは きまっているので すぐ 作る
				self:_call("roomCreate", id, "random", 4, true, nil, self.kindDiff)
			elseif ri.state == "Recruiting" then
				self:_call("roomJoin", id)
			end
		end)
		self.kindRows[i] = { frame = r, stroke = st, name = nm, badge = badge, badgeText = bt, info = info, count = count, host = host, btn = b }
	end
end

function UI:openKindRooms(kind: string)
	local ks = KIND_STYLE[kind]
	if not ks then
		return
	end
	self.kindShown = kind
	local t = self.kindWin:FindFirstChild("Title", true) :: TextLabel?
	if t then
		t.Text = Lang.t(ks.title)
	end
	self:open(self.kindWin)
	self:_refreshKindRows()
	self:_call("refreshRooms")
end

function UI:_refreshKindRows()
	if not self.kindRows then
		return
	end
	local kind = self.kindShown
	local ks = KIND_STYLE[kind] or KIND_STYLE.raid
	local first = GameConfig.roomFirst(kind)
	local count = kind == "farm" and GameConfig.Rooms.Farm or GameConfig.Rooms.Raid
	local mine = self.myRoom and self.myRoom.id
	for i, row in self.kindRows do
		local id = first + i - 1
		row.frame.Visible = i <= count
		local r = self.rooms and self.rooms[id]
		row.name.TextColor3 = YELLOW
		if not r or r.state == "Empty" then
			row.badge.BackgroundColor3 = GREY
			row.badgeText.Text = STATE_TEXT.Empty
			row.stroke.Color = INK
			row.info.Text = Lang.t(ks.note) .. diffTag(self.kindDiff)
			row.count.Text = ""
			row.host.Visible = false
			row.btn.Text = "作る"
			row.btn.BackgroundColor3 = ks.color
			row.btn.Visible = mine == nil
		else
			row.badge.BackgroundColor3 = STATE_COLOR[r.state] or GREY
			row.badgeText.Text = STATE_TEXT[r.state] or r.state
			row.stroke.Color = mine == id and YELLOW or INK
			row.info.Text = Lang.name(r.stageName or "") .. diffTag(r.diff)
			row.count.Text = ("%d/%d"):format(r.count, r.max)
			row.host.Visible = true
			row.host.Text = r.hostName or ""
			Style.icon(row.host, Art.Icon.crown)
			if mine == id then
				row.btn.Text = "入っている"
				row.btn.BackgroundColor3 = GREY
				row.btn.Visible = true
			elseif r.state == "InMatch" then
				row.btn.Visible = false
			elseif r.count >= r.max then
				row.btn.Text = "満員"
				row.btn.BackgroundColor3 = GREY
				row.btn.Visible = true
			else
				row.btn.Text = "入る"
				row.btn.BackgroundColor3 = GREEN
				row.btn.Visible = true
			end
		end
	end
end

-- その しゅるいで 人を まっている へやの かず
function UI:recruitingRooms(kind: string): number
	local n = 0
	for _, r in self.rooms or {} do
		if r.kind == kind and r.state == "Recruiting" then
			n += 1
		end
	end
	return n
end

function UI:openRooms()
	self:open(self.roomsWin)
	self:_call("refreshRooms")
end

function UI:openCreate(id: number)
	self.createRoomId = id
	local t = self.createWin:FindFirstChild("Title", true) :: TextLabel?
	if t then
		t.Text = Lang.f("ROOM %d を作る", id)
	end
	self:open(self.createWin)
	task.spawn(function()
		self:_refreshCreatePeople(self:_call("roomPeople") or {})
	end)
end

function UI:setRooms(list: { any })
	self.rooms = list
	local mine = self.myRoom and self.myRoom.id
	for i, row in self.roomRows do
		local r = list[i]
		if r then
			row.badge.BackgroundColor3 = STATE_COLOR[r.state] or GREY
			row.badgeText.Text = STATE_TEXT[r.state] or r.state
			row.stroke.Color = mine == i and YELLOW or INK
			if r.state == "Empty" then
				row.info.Text = "だれもいないよ。部屋を作ろう！"
				row.count.Text = ""
				row.host.Visible = false
				row.btn.Text = "作る"
				row.btn.BackgroundColor3 = PURPLE
				row.btn.Visible = mine == nil
			else
				row.info.Text = Lang.f("%s ・ %s", r.stageName, r.twist and twistName(r.twist) or r.giant and "巨大戦" or r.team and "2対2" or r.bots and "NPCあり" or "人だけ")
				row.count.Text = ("%d/%d"):format(r.count, r.max)
				row.host.Visible = true
				row.host.Text = r.hostName or ""
				Style.icon(row.host, Art.Icon.crown)
				if mine == i then
					row.btn.Text = "入っている"
					row.btn.BackgroundColor3 = GREY
					row.btn.Visible = true
				elseif r.state == "InMatch" then
					row.btn.Visible = false
				elseif r.count >= r.max then
					row.btn.Text = "満員"
					row.btn.BackgroundColor3 = GREY
					row.btn.Visible = true
				else
					row.btn.Text = "入る"
					row.btn.BackgroundColor3 = GREEN
					row.btn.Visible = true
				end
			end
		end
	end
	self:_refreshKindRows()
	self:_call("updateGates", list)
end

-- じぶんの へや（右がわの 小さな まど）
--  上から：モード（アイコン＋名前）→「いま やること」の 帯 → メンバーの 枠（人数ぶん）→ 大きい ボタン → 招待／ぬける
local MY_W, MY_H = 270, 380
function UI:_buildMyRoom()
	local f = new("Frame", { Name = "MyRoom", Size = UDim2.fromOffset(MY_W, MY_H), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, self.top + 76), BackgroundColor3 = Style.PANEL, Visible = false, ZIndex = 5 }, self.gui)
	corner(f, 16)
	stroke(f, 3)
	self.myScale = new("UIScale", {}, f)
	-- 見出し：モードの アイコン ＋ 名前 ＋ へや番号
	local head = new("Frame", { Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = PURPLE, ZIndex = 5 }, f)
	corner(head, 16)
	new("Frame", { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 1, -16), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 5 }, head).Name = "Fill"
	self.myHead = head
	self.myIcon = image(head, "", { Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(6, 5), ZIndex = 7 })
	self.myTitle = label(head, { Size = UDim2.new(1, -66, 0, 28), Position = UDim2.fromOffset(60, 5), Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7 })
	self.myInfo = label(head, { Size = UDim2.new(1, -66, 0, 20), Position = UDim2.fromOffset(60, 33), Text = "", Font = JP2, TextColor3 = rgb(235, 225, 255), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7 })
	-- 「いま やること」
	local st = new("Frame", { Size = UDim2.new(1, -16, 0, 44), Position = UDim2.fromOffset(8, 64), BackgroundColor3 = rgb(60, 50, 20), ZIndex = 6 }, f)
	corner(st, 10)
	self.myStatusStroke = stroke(st, 2, YELLOW)
	self.myStatusIcon = image(st, Art.UI.ic.wait, { Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(6, 7), ZIndex = 7 })
	self.myStatus = label(st, { Size = UDim2.new(1, -46, 1, -6), Position = UDim2.fromOffset(40, 3), Text = "", Font = JP2, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7 })
	self.myStatusBox = st
	-- メンバーの 枠
	local list = new("Frame", { Size = UDim2.new(1, -16, 0, 4 * 34 + 3 * 4), Position = UDim2.fromOffset(8, 116), BackgroundTransparency = 1, ZIndex = 6 }, f)
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	self.myList = list
	self.mySlots = {}
	for i = 1, 4 do
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Style.ROW, LayoutOrder = i, ZIndex = 6 }, list)
		corner(row, 8)
		local rs = stroke(row, 2, INK)
		local face = new("Frame", { Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = rgb(40, 30, 60), ZIndex = 7 }, row)
		corner(face, 14)
		local faceImg = image(face, "", { Size = UDim2.fromScale(1, 1), ZIndex = 8 })
		corner(faceImg, 14)
		local crown = image(row, Art.Icon.crown, { Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(18, -6), Rotation = 15, ZIndex = 9, Visible = false })
		local nm = label(row, { Size = UDim2.new(1, -128, 1, -8), Position = UDim2.fromOffset(36, 4), Text = "", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7 })
		local chip = new("Frame", { Size = UDim2.fromOffset(84, 24), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -5, 0.5, 0), BackgroundColor3 = GREY, ZIndex = 7 }, row)
		corner(chip, 12)
		local chipT = label(chip, { Size = UDim2.new(1, -6, 1, -4), Position = UDim2.fromOffset(3, 2), Text = "", ZIndex = 8 })
		-- 2対2：あいての チームの 枠を おすと うつる
		local tap = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 10 }, row)
		tap.Activated:Connect(function()
			local r = self.myRoom
			local t = i <= 2 and 1 or 2
			if r and r.team and r.state ~= "InMatch" and self.myTeam ~= t then
				self.ctx.fx:play("click")
				self:_call("roomTeam", t)
			end
		end)
		self.mySlots[i] = { row = row, stroke = rs, face = face, faceImg = faceImg, crown = crown, name = nm, chip = chip, chipText = chipT }
	end
	-- 大きい ボタン（親：スタート ／ 子：準備OK）
	self.myMain = button(f, "スタート！", GREEN, { Size = UDim2.new(1, -16, 0, 52), Position = UDim2.new(0, 8, 1, -100), ZIndex = 6 })
	self.myMain.Activated:Connect(function()
		self.ctx.fx:play("click")
		local r = self.myRoom
		if not r or r.state == "InMatch" then
			return
		end
		if r.hostId == player.UserId then
			self:_call("roomStart")
		else
			local me
			for _, m in r.members do
				if m.id == player.UserId then
					me = m
				end
			end
			self:_call("roomReady", not (me and me.ready))
		end
	end)
	-- 招待 ／ ぬける
	local inv = button(f, "招待", rgb(40, 140, 220), { Size = UDim2.new(0.5, -12, 0, 38), Position = UDim2.new(0, 8, 1, -44), ZIndex = 6 })
	Style.icon(inv, Art.UI.ic.gift)
	inv.Activated:Connect(function()
		self.ctx.fx:play("click")
		self:openInvite()
	end)
	local leave = button(f, "ぬける", rgb(90, 60, 70), { Size = UDim2.new(0.5, -12, 0, 38), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 1, -44), ZIndex = 6 })
	Style.icon(leave, Art.UI.ic.door)
	leave.Activated:Connect(function()
		self.ctx.fx:play("click")
		self:_call("roomLeave")
	end)
	self.myRoomFrame = f
	-- 画面の 大きさが かわったら 入れなおす（右下の タッチボタンに かからない）
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		self:_fitMyRoom()
	end)
	if self.touchHolder then
		self.touchHolder:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
			self:_fitMyRoom()
		end)
	end
	self:_fitMyRoom()
end

-- 上は スマホアイコンの 下、下は タッチボタン（右下）の 上に おさまる 大きさ
function UI:_fitMyRoom()
	local f = self.myRoomFrame
	if not f then
		return
	end
	local vp = workspace.CurrentCamera.ViewportSize
	local sc = math.clamp(math.min(vp.Y / 760, vp.X / 1444), 0.55, 1)
	local top = self.top + 76
	local bottom = vp.Y - 12
	if self.touchHolder and self.touchHolder.AbsoluteSize.Y > 0 then
		bottom = math.min(bottom, self.touchHolder.AbsolutePosition.Y - 6)
	end
	local room = math.max(80, bottom - top)
	if room / MY_H < 0.6 and self.touchHolder and vp.Y > 200 then
		-- スマホ：ボタンの 上では せまいので、ボタンの 左よこに 大きく 出す
		top = self.top + 4
		f.Position = UDim2.fromOffset(self.touchHolder.AbsolutePosition.X - 10, top)
		self.myScale.Scale = math.clamp((vp.Y - 8 - top) / MY_H, 0.42, 0.72)
		return
	end
	f.Position = UDim2.new(1, -12, 0, top)
	self.myScale.Scale = math.max(0.42, math.min(sc, room / MY_H))
end

local KIND_ICON = { vs = "vs", raid = "raid", farm = "farm" }

-- 2対2 の チームの 色
local TEAM_COLOR = { red = rgb(235, 60, 70), blue = rgb(50, 130, 255) }

function UI:setMyRoom(info: any)
	self.myRoom = info
	local f = self.myRoomFrame
	if not info then
		f.Visible = false
		self.feed.Visible = true
		self.avatarBtn.Visible = true
		self.pet.btn.Visible = true
		self.pass:refresh()
		self:setRooms(self.rooms)
		return
	end
	f.Visible = self.mode == "lobby"
	self.feed.Visible = not f.Visible
	self.pet.btn.Visible = not f.Visible
	self.avatarBtn.Visible = not f.Visible -- へやの パネルと おなじ 場所
	self.pass:refresh()
	self:_fitMyRoom()
	local kind = KIND_ICON[info.kind] or "vs"
	local ks = KIND_STYLE[kind]
	local color = ks and ks.color or PURPLE
	self.myHead.BackgroundColor3 = color
	local fill = self.myHead:FindFirstChild("Fill") :: Frame?
	if fill then
		fill.BackgroundColor3 = color
	end
	if kind == "raid" then
		self.myIcon.Image = Art.Raid.Face[RaidConfig.today(os.time()).Id] or Art.Raid.Gate
		self.myTitle.Text = Lang.f("レイド ・ 部屋%d", info.index or 1)
		self.myInfo.Text = Lang.f("ボス：%s", Lang.name(info.stageName or "")) .. diffTag(info.diff)
	elseif kind == "farm" then
		self.myIcon.Image = Art.Farm.Icon
		self.myTitle.Text = Lang.f("スライム ・ 部屋%d", info.index or 1)
		self.myInfo.Text = Lang.f("%d分 ・ コインかせぎ", FarmConfig.Time // 60) .. diffTag(info.diff)
	else
		self.myIcon.Image = Art.UI.ic.vs
		self.myTitle.Text = Lang.f("対戦 ・ ROOM %d", info.id)
		self.myInfo.Text = Lang.f("%s ・ %s", Lang.name(info.stageName or ""), info.twist and Lang.t(twistName(info.twist)) or info.giant and Lang.t("巨大戦") or info.bots and Lang.t("NPCあり") or Lang.t("人だけ"))
		if info.giant then
			local nm = "NPC"
			for _, m in info.members do
				if m.id == info.giantNext then
					nm = m.name
				end
			end
			self.myInfo.Text = Lang.f("巨大戦 ・ 次の巨大：%s", nm)
		end
	end
	-- メンバー
	local amHost = info.hostId == player.UserId
	local meReady = false
	local waiting = 0
	for _, m in info.members do
		if m.id == player.UserId then
			meReady = m.ready
		end
		if not m.host and not m.ready then
			waiting += 1
		end
	end
	-- 2対2：上の 2枠が 赤、下の 2枠が 青
	local seats = info.members
	self.myTeam = nil
	if info.team then
		seats = {}
		for _, m in info.members do
			local base = m.team == 2 and 2 or 0
			seats[seats[base + 1] and base + 2 or base + 1] = m
			if m.id == player.UserId then
				self.myTeam = m.team
			end
		end
	end
	for i, sl in self.mySlots do
		local m = seats[i]
		sl.row.Visible = i <= info.max
		if m then
			local me = m.id == player.UserId
			sl.row.BackgroundColor3 = me and rgb(80, 40, 130) or Style.ROW
			sl.row.BackgroundTransparency = 0
			sl.stroke.Color = me and YELLOW or INK
			sl.face.Visible = true
			sl.faceImg.Image = (typeof(m.id) == "number" and m.id > 0) and ("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48"):format(m.id) or ""
			sl.crown.Visible = m.host == true
			sl.name.Text = m.name
			sl.name.TextColor3 = me and YELLOW or Color3.new(1, 1, 1)
			sl.name.Position = UDim2.fromOffset(36, 4)
			if m.host then
				sl.chip.BackgroundColor3 = color
				sl.chipText.Text = "親"
			elseif m.ready then
				sl.chip.BackgroundColor3 = GREEN
				sl.chipText.Text = "準備OK"
			else
				sl.chip.BackgroundColor3 = rgb(200, 140, 30)
				sl.chipText.Text = "準備中…"
			end
			sl.chip.Visible = true
		else
			-- あいている 枠
			sl.row.BackgroundColor3 = Style.ROW
			sl.row.BackgroundTransparency = 0.55
			sl.stroke.Color = rgb(90, 80, 120)
			sl.face.Visible = false
			sl.crown.Visible = false
			sl.name.Position = UDim2.fromOffset(10, 4)
			sl.name.TextColor3 = rgb(170, 165, 195)
			sl.name.Text = Lang.t(info.bots and "空き（NPCが入る）" or "空き（招待しよう）")
			sl.chip.Visible = false
		end
		if info.team then
			local col = TEAM_COLOR[i <= 2 and "red" or "blue"]
			sl.row.BackgroundColor3 = col:Lerp(INK, m and 0.35 or 0.6)
			sl.row.BackgroundTransparency = m and 0 or 0.25
			sl.stroke.Color = m and m.id == player.UserId and YELLOW or col
			if not m and self.myTeam ~= (i <= 2 and 1 or 2) then
				sl.name.Text = Lang.t("押すとこのチームへ")
			end
		end
	end
	-- いま やること
	local need = (kind == "vs" and not info.bots) and 2 or 1
	local msg, icon, good
	if info.state == "InMatch" then
		msg, icon, good = "試合中…", Art.UI.ic.wait, false
	elseif amHost then
		if info.count < need then
			msg, icon, good = "あと1人必要！「招待」で友だちをよぼう", Art.UI.ic.gift, false
		elseif waiting > 0 then
			msg, icon, good = Lang.f("みんなの「準備OK」を待っています（あと%d人）", waiting), Art.UI.ic.wait, false
		else
			msg, icon, good = "準備完了！「スタート！」を押そう", Art.UI.ic.start, true
		end
	elseif meReady then
		msg, icon, good = "親がスタートするのを待っています…", Art.UI.ic.wait, false
	else
		msg, icon, good = "下の「準備OK！」を押してね", Art.UI.ic.ready, true
	end
	self.myStatus.Text = Lang.t(msg)
	self.myStatusIcon.Image = icon or ""
	self.myStatusBox.BackgroundColor3 = good and rgb(30, 80, 40) or rgb(60, 50, 20)
	self.myStatusStroke.Color = good and GREEN or YELLOW
	-- 大きい ボタン
	if info.state == "InMatch" then
		self.myMain.Text = "試合中…"
		self.myMain.BackgroundColor3 = GREY
		Style.icon(self.myMain, Art.UI.ic.wait)
	elseif amHost then
		self.myMain.Text = info.canStart and "スタート！" or "待っています…"
		Style.icon(self.myMain, info.canStart and Art.UI.ic.start or Art.UI.ic.wait)
		self.myMain.BackgroundColor3 = info.canStart and GREEN or GREY
	else
		self.myMain.Text = meReady and "準備やめる" or "準備OK！"
		Style.icon(self.myMain, (not meReady) and Art.UI.ic.ready or nil)
		self.myMain.BackgroundColor3 = meReady and GREY or GREEN
	end
	-- 押してほしい ときは ボタンが ふわっと 光る
	self:_pulseMyMain(good == true and info.state ~= "InMatch")
	self:setRooms(self.rooms)
end

function UI:_pulseMyMain(on: boolean)
	self.myPulse = on
	if not on or self.myPulsing then
		return
	end
	self.myPulsing = true
	task.spawn(function()
		local b = self.myMain
		local sc = b:FindFirstChildOfClass("UIScale") or new("UIScale", {}, b)
		while self.myPulse and self.myRoomFrame.Visible do
			local t = os.clock()
			sc.Scale = 1 + 0.035 * math.sin(t * 6)
			task.wait()
		end
		sc.Scale = 1
		self.myPulsing = false
	end)
end

function UI:setGatePrompt(id: number?)
	if self.mode ~= "lobby" or self:anyOpen() then
		-- まどの うしろに のこさない（連打で うしろの ボタンが おされる）
		self.gateKind = nil
		self.gatePrompt.Visible = false
		return
	end
	-- id = -1 は 日替わりレイドの ゲート
	if id == -1 and self.mode == "lobby" and not self.raidWin.Visible then
		self.gateKind = "raid"
		self.gatePrompt.Text = "日替わりレイド"
		Style.icon(self.gatePrompt, Art.Raid.Gate)
		self.gatePrompt.BackgroundColor3 = rgb(190, 30, 55)
		self.gatePrompt.Visible = true
		return
	end
	-- id = -2 は ストーリーの 扉
	if id == -2 and self.mode == "lobby" and not self.storyWin.Visible then
		self.gateKind = "story"
		self.gatePrompt.Text = "ストーリー"
		Style.icon(self.gatePrompt, Art.UI.ic.story)
		self.gatePrompt.BackgroundColor3 = rgb(40, 110, 220)
		self.gatePrompt.Visible = true
		return
	end
	-- id = -3 は スライム・ラッシュの 扉
	if id == -3 and self.mode == "lobby" and not self.farmWin.Visible then
		self.gateKind = "farm"
		self.gatePrompt.Text = "スライム・ラッシュ"
		Style.icon(self.gatePrompt, Art.Farm.Icon)
		self.gatePrompt.BackgroundColor3 = rgb(140, 60, 230)
		self.gatePrompt.Visible = true
		return
	end
	-- id = -4 は 練習部屋の 扉と 練習人形の 前
	if id == -4 and self.mode == "lobby" then
		self.gateKind = "practice"
		self.gatePrompt.Text = "練習部屋"
		Style.icon(self.gatePrompt, Art.UI.ic.dummy)
		self.gatePrompt.BackgroundColor3 = rgb(30, 130, 170)
		self.gatePrompt.Visible = true
		return
	end
	-- id = 0 は ガチャの ポッド
	if id == 0 and self.mode == "lobby" and not (self.gacha and self.gacha:isOpen()) then
		self.gateKind = "lab"
		self.gatePrompt.Text = "ミュータント ガチャ"
		Style.icon(self.gatePrompt, Art.UI.ic.dna)
		self.gatePrompt.BackgroundColor3 = rgb(30, 150, 90)
		self.gatePrompt.Visible = true
		return
	end
	self.gateKind = "room"
	self.gatePrompt.BackgroundColor3 = RED
	if id and id > 0 then
		self.gatePrompt.Text = Lang.f("ROOM %d を開く", id)
		Style.icon(self.gatePrompt, Art.UI.ic.door)
		self.gatePrompt.Visible = true
	else
		self.gatePrompt.Visible = false
	end
end

----------------------------------------------------------------- ショップ
-- レア度（ねだんで きめる）と 手に入れかたの リボン
local RARITY = {
	{ Max = 400, Name = "コモン", Color = rgb(120, 140, 170) },
	{ Max = 900, Name = "レア", Color = rgb(60, 150, 255) },
	{ Max = 1600, Name = "エピック", Color = rgb(170, 70, 255) },
	{ Max = math.huge, Name = "レジェンド", Color = rgb(255, 180, 30) },
}
local function itemTag(it: any): (string?, Color3)
	if it.Pass then
		local pass = PassConfig.get(it.Pass)
		return (pass and pass.Vip) and "VIP" or "パス", rgb(255, 190, 30)
	elseif it.Season then
		return "シーズン限定", rgb(70, 140, 240)
	elseif it.Medal then
		return "レイド限定", rgb(220, 50, 80)
	elseif it.Gacha then
		return "ガチャ限定", rgb(255, 90, 180)
	elseif (it.Price or 0) <= 0 then
		return nil, rgb(90, 90, 110)
	end
	for _, r in RARITY do
		if it.Price <= r.Max then
			return r.Name, r.Color
		end
	end
	return nil, GREY
end

function UI:_buildShop()
	local win, body = Style.window(self.gui, "ショップ（見た目だけ）", 700, 450, Art.UI.ic.shop)
	self.shopWin = win
	-- タブ：オーラ ／ ナンバー（％の 数字）
	local tabs = new("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1 }, body)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, tabs)
	-- 進化アバターは 本物の 動きで 見る 画面へ
	local av = button(tabs, "アバター", rgb(230, 50, 90), { Size = UDim2.fromOffset(128, 42), LayoutOrder = 9 })
	Style.icon(av, Art.UI.ic.dna)
	av.Activated:Connect(function()
		self.ctx.fx:play("click")
		self:openAvatar()
	end)
	self.shopTabs = {}
	local pages = {}
	self.koshop = ShopUI.new(self, body)
	pages.daily, pages.ko = self.koshop.daily, self.koshop.ko
	for i, tb in { { "daily", "日替わり", Art.UI.ic.stopwatch }, { "ko", "KO演出", Art.UI.ic.ko }, { "aura", "オーラ", Art.UI.ic.aura }, { "number", "ナンバー", Art.UI.ic.star2 } } do
		local bt = button(tabs, tb[2], PURPLE, { Size = UDim2.fromOffset(128, 42), LayoutOrder = i })
		Style.icon(bt, tb[3])
		bt.Activated:Connect(function()
			self.ctx.fx:play("click")
			self:_shopTab(tb[1])
		end)
		self.shopTabs[tb[1]] = bt
		if pages[tb[1]] then
			continue
		end
		local grid = new("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -52), Position = UDim2.fromOffset(0, 52), BackgroundTransparency = 1, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, Visible = false }, body)
		new("UIGridLayout", { CellSize = UDim2.fromOffset(150, 200), CellPadding = UDim2.fromOffset(10, 12), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
		new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8) }, grid)
		pages[tb[1]] = grid
	end
	self.shopPages = pages
	self.shopCards = {}
	self.numCards = {}
	for _, a in CosmeticConfig.Auras do
		self.shopCards[a.Id] = self:_shopCard(pages.aura, a, "aura")
	end
	for _, n in CosmeticConfig.Numbers do
		self.numCards[n.Id] = self:_shopCard(pages.number, n, "number")
	end
	self:_shopTab("daily")
	-- オーラの 絵を さきに 読みこんで おく（ひらいた とき からっぽに ならない ように）
	task.spawn(function()
		local list = {}
		for _, c in self.shopCards do
			table.insert(list, c.art)
		end
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(list)
		end)
	end)
	-- 見本を うごかす（ひらいて いる ときだけ）
	win:GetPropertyChangedSignal("Visible"):Connect(function()
		if not win.Visible or self.shopLoop then
			return
		end
		self.shopLoop = true
		task.spawn(function()
			local t = 0
			while win.Visible and win.Parent do
				t += task.wait(0.05)
				if pages.aura.Visible then
					for _, c in self.shopCards do
						if c.card.Visible then
							c.art.Position = UDim2.new(0.5, 0, 0.5, math.sin(t * 2.4 + c.phase) * 3)
						end
					end
				elseif pages.daily.Visible then
					self.koshop:tick()
				elseif pages.number.Visible then
					for id, c in self.numCards do
						Style.number(c.art, id, c.demo)
					end
				end
			end
			self.shopLoop = false
		end)
	end)
end

function UI:_shopTab(tab: string)
	self.shopTab = tab
	for k, bt in self.shopTabs do
		bt.BackgroundColor3 = k == tab and rgb(255, 200, 40) or rgb(70, 55, 100)
		bt.TextColor3 = Color3.new(1, 1, 1)
	end
	for k, pg in self.shopPages do
		pg.Visible = k == tab
	end
end

-- 1まいの カード（上に 見本、まん中に 名前、下に ボタン）
function UI:_shopCard(parent: Instance, it: any, kind: string): any
	local tagText, tagColor = itemTag(it)
	local main = it.Colors[math.min(#it.Colors, 2)] or Color3.new(1, 1, 1)
	local c = new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = it.Order }, parent)
	corner(c, 14)
	local st = stroke(c, 3)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, tagColor:Lerp(rgb(30, 16, 50), 0.45)), ColorSequenceKeypoint.new(0.6, rgb(32, 18, 52)), ColorSequenceKeypoint.new(1, rgb(20, 11, 34)) }) }, c)
	-- 見本の 台（まん中が あかるい）
	-- ClipsDescendants は つかわない（角丸＋きりぬきの 中の 絵が スマホで 出ない ことが ある）
	local stage = new("Frame", { Size = UDim2.new(1, -14, 0, 112), Position = UDim2.fromOffset(7, 8), BackgroundColor3 = main }, c)
	corner(stage, 10)
	stroke(stage, 2)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(20, 10, 34), rgb(20, 10, 34)), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.75, 0.55), NumberSequenceKeypoint.new(1, 0.25) }) }, stage)
	new("Frame", { Size = UDim2.new(1, 0, 0, 3), Position = UDim2.new(0, 0, 1, -22), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.8, BorderSizePixel = 0 }, stage)
	local art
	local demo = 0
	if kind == "aura" then
		art = image(stage, Art.Aura[it.Id] or "", { Size = UDim2.fromOffset(96, 96), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 3 })
	else
		demo = ({ 0, 42, 87, 123, 156 })[it.Order % 5 + 1] or 88
		art = label(stage, { Size = UDim2.new(1, -16, 0, 70), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Text = demo .. "%", TextStrokeTransparency = 1, Rotation = -4 })
		Style.number(art, it.Id, demo)
	end
	-- 手に入れかた／レア度の リボン
	if tagText then
		local rt = new("Frame", { Size = UDim2.fromOffset(92, 22), Position = UDim2.fromOffset(-6, -8), BackgroundColor3 = tagColor, Rotation = -6, ZIndex = 3 }, c)
		corner(rt, 6)
		stroke(rt, 2)
		label(rt, { Size = UDim2.new(1, -6, 1, -2), Position = UDim2.fromOffset(3, 1), Text = tagText, Font = tagText == "VIP" and EN or JP2, ZIndex = 4 })
	end
	-- もっている しるし
	local own = image(c, Art.UI.check, { Size = UDim2.fromOffset(30, 30), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 4, 0, -6), Visible = false, ZIndex = 4 })
	label(c, { Size = UDim2.new(1, -10, 0, 26), Position = UDim2.fromOffset(5, 124), Text = it.Name })
	local b = button(c, "", GREEN, { Size = UDim2.new(1, -16, 0, 42), Position = UDim2.new(0, 8, 1, -50) })
	local pass = it.Pass and PassConfig.get(it.Pass)
	b.Activated:Connect(function()
		self.ctx.fx:play("click")
		local prof = self.ctx.state.profile or {}
		local owned = kind == "aura" and (prof.OwnedAuras or {}) or (prof.OwnedNumbers or {})
		if owned[it.Id] or (kind == "number" and it.Id == "classic") then
			self:_call(kind == "aura" and "equipAura" or "equipNumber", it.Id)
		elseif pass then
			-- Robux の 画面は Roblox が 出す（買ったら サーバーが すぐ わたす）
			pcall(function()
				MarketplaceService:PromptGamePassPurchase(player, pass.Id)
			end)
		else
			self:_call(kind == "aura" and "buyAura" or "buyNumber", it.Id)
		end
	end)
	return { btn = b, stroke = st, aura = it, item = it, card = c, art = art, own = own, demo = demo, phase = it.Order * 1.3, tag = tagColor }
end

function UI:openGacha(jobId: string?)
	if self.mode ~= "lobby" then
		return
	end
	self:closeAll()
	if jobId then
		for _, bn in GachaConfig.Banners do
			for i, id in bn.Pickup do
				if id == "j_" .. jobId then
					self.gacha.banner, self.gacha.pick = bn, i
				end
			end
		end
	end
	self.gacha:open()
end

-- むりょうガチャの しるし
function UI:refreshGacha()
	local prof = self.ctx.state.profile or {}
	local g = prof.Gacha or {}
	if self.gachaBadge then
		self.gachaBadge.Visible = prof.GachaDay ~= nil and g.FreeDay ~= prof.GachaDay
	end
	if self.gacha and self.gacha.root.Visible then
		self.gacha:refresh()
	end
end

function UI:openRaid()
	if self.mode ~= "lobby" then
		return
	end
	self:closeAll()
	self.raid:open()
end

-- スライム・ラッシュ（コインかせぎ）
function UI:openFarm()
	if self.mode ~= "lobby" then
		return
	end
	self:closeAll()
	self.farm:open()
end

function UI:farmFly(world: Vector3, coins: number, total: number, mine: boolean)
	self.farm:fly(world, coins, total, mine)
end

-- レイドの しるし（きょう まだ クリアしていない）と 顔
function UI:refreshRaid()
	if self.raidBadge then
		self.raidBadge.Visible = self.raid:needsClear() and self.diamond:left("raid") > 0
	end
	if self.menuRaidIcon then
		self.menuRaidIcon.Image = Art.Raid.Face[RaidConfig.today(os.time()).Id] or Art.Raid.Gate
	end
	if self.raidWin.Visible then
		self.raid:refresh(nil)
	end
end

function UI:openAvatar(job: string?)
	self.avatar:open(job)
end

-- なにか まどが ひらいて いるか
function UI:anyOpen(): boolean
	for _, w in { self.typeWin, self.roomsWin, self.createWin, self.shopWin, self.setWin, self.pet and self.pet.win, self.tutWin, self.storyWin, self.raidWin, self.farmWin, self.diaWin, self.dailyWin, self.rankWin, self.inviteWin, self.kindWin, self.event.win, self.mastery.win, self.pass.win, self.week.win, self.admin.win, self.offer.win, self.news.win, self.guide.win, self.talk and self.talk.root, self.unlockUi and self.unlockUi.root, self.avatar.root, self.gacha.root, self.gacha.show } do
		if w and w.Visible then
			return true
		end
	end
	return false
end

-- tab … daily（はじめ）/ ko / aura / number
function UI:openShop(tab: string?)
	self:_shopTab(tab or "daily")
	self:refreshShop()
	self:open(self.shopWin)
end

function UI:refreshShop()
	local prof = self.ctx.state.profile or {}
	local coins = prof.Coins or 0
	local medals = prof.Raid and prof.Raid.Medals or 0
	local function fill(cards: any, owned: any, equipped: string)
		for id, c in cards do
			local it = c.item
			local has = owned[id] == true
			-- ガチャ限定は もっている ときだけ ならべる
			c.card.Visible = not it.Gacha or has
			c.own.Visible = has and equipped ~= id
			Style.icon(c.btn, nil)
			if equipped == id then
				c.btn.Text = "装備中"
				c.btn.BackgroundColor3 = GREY
				c.stroke.Color = INK
				Style.mark(c.card, true, 44, 7)
			else
				Style.mark(c.card, false)
				c.stroke.Thickness = 3
				c.stroke.Color = it.Pass and rgb(255, 210, 60) or INK
				if has then
					c.btn.Text = "つける"
					c.btn.BackgroundColor3 = PURPLE
				elseif it.Pass then
					local pass = PassConfig.get(it.Pass)
					c.btn.Text = pass and tostring(pass.Price) or "?"
					Style.icon(c.btn, ROBUX)
					c.btn.BackgroundColor3 = rgb(230, 160, 20)
				elseif it.Medal then
					-- レイドメダルで こうかん
					c.btn.Text = tostring(it.Medal)
					Style.icon(c.btn, Art.Raid.Medal)
					c.btn.BackgroundColor3 = medals >= it.Medal and rgb(200, 60, 80) or rgb(70, 60, 80)
				else
					c.btn.Text = tostring(it.Price)
					Style.icon(c.btn, Art.Icon.coin)
					c.btn.BackgroundColor3 = coins >= it.Price and GREEN or rgb(70, 60, 80)
				end
			end
		end
	end
	fill(self.shopCards, prof.OwnedAuras or { none = true }, prof.Aura or "none")
	local on = table.clone(prof.OwnedNumbers or {})
	on.classic = true
	fill(self.numCards, on, prof.Number or "classic")
	self.koshop:refresh()
end

----------------------------------------------------------------- せってい
function UI:_buildSettings()
	local win, body = Style.window(self.gui, "設定", 460, 516, Art.Icon.gear)
	self.setWin = win
	-- 管理者だけ：設定の 見出しの 右に「管理者メニュー」
	self.admin = AdminUI.new(self)
	local ab = button(win, "管理者メニュー", rgb(200, 44, 66), { Size = UDim2.fromOffset(212, 40), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -52, 0, -16), ZIndex = 44, Visible = false })
	ab.Activated:Connect(function()
		self.ctx.fx:play("click")
		self:closeAll()
		self.admin:open()
	end)
	self.adminBtn = ab
	Style.icon(label(body, { Size = UDim2.fromOffset(180, 36), Position = UDim2.fromOffset(10, 14), Text = "BGM", TextXAlignment = Enum.TextXAlignment.Left }), Art.UI.ic.music)
	local mb = button(body, "ON", GREEN, { Size = UDim2.fromOffset(150, 50), Position = UDim2.new(1, -160, 0, 8) })
	mb.Activated:Connect(function()
		self.ctx.fx:play("click")
		self:_call("setMusic", not self.ctx.fx.musicOn)
	end)
	self.musicBtn = mb
	-- 画面の ゆれ（よいやすい 人は OFF）
	Style.icon(label(body, { Size = UDim2.fromOffset(220, 36), Position = UDim2.fromOffset(10, 78), Text = "画面のゆれ", TextXAlignment = Enum.TextXAlignment.Left }), Art.UI.ic.warn)
	local sb = button(body, "ON", GREEN, { Size = UDim2.fromOffset(150, 50), Position = UDim2.new(1, -160, 0, 72) })
	sb.Activated:Connect(function()
		self.ctx.fx:play("click")
		self:_call("setShake", self.ctx.fx.shakeOff == true)
	end)
	self.shakeBtn = sb
	-- カメラ：横／3D
	Style.icon(label(body, { Size = UDim2.fromOffset(220, 36), Position = UDim2.fromOffset(10, 142), Text = "カメラ", TextXAlignment = Enum.TextXAlignment.Left }), Art.UI.ic.goggles)
	local c3 = button(body, "横", PURPLE, { Size = UDim2.fromOffset(150, 50), Position = UDim2.new(1, -160, 0, 136) })
	c3.Activated:Connect(function()
		self.ctx.fx:play("click")
		self:_call("setCam3D", self.ctx.cam.is3D ~= true)
		if self.ctx.cam.is3D then
			self:notice(UserInputService.TouchEnabled and "ドラッグでカメラ回転、2本指でズーム、2回タップで元に戻る" or "ホイールでズーム、ホイールを押しながら動かすとカメラ回転")
		end
	end)
	self.camBtn = c3
	-- ほかの 人の ペット
	Style.icon(label(body, { Size = UDim2.fromOffset(250, 36), Position = UDim2.fromOffset(10, 206), Text = "ほかの人のペット", TextXAlignment = Enum.TextXAlignment.Left }), Art.UI.ic.pet)
	local pb = button(body, "表示", GREEN, { Size = UDim2.fromOffset(150, 50), Position = UDim2.new(1, -160, 0, 200) })
	pb.Activated:Connect(function()
		self.ctx.fx:play("click")
		self.pet:toggleOthers()
	end)
	self.petsBtn = pb
	local tb = button(body, "チュートリアル", GREEN, { Size = UDim2.new(0.6, -15, 0, 54), Position = UDim2.new(0.4, 5, 0, 266), TextWrapped = false })
	Style.icon(tb, Art.UI.ic.dummy)
	tb.Activated:Connect(function()
		self.ctx.fx:play("click")
		self:closeAll()
		self:_call("startTutorial")
	end)
	local hb = button(body, "遊び方", PURPLE, { Size = UDim2.new(0.4, -15, 0, 54), Position = UDim2.fromOffset(10, 266) })
	Style.icon(hb, Art.UI.ic.help)
	hb.Activated:Connect(function()
		self.ctx.fx:play("click")
		self:closeAll()
		self:showTutorial()
	end)
	-- コード 入力
	local box = new("TextBox", { Size = UDim2.new(1, -170, 0, 50), Position = UDim2.fromOffset(10, 336), BackgroundColor3 = Color3.new(1, 1, 1), TextColor3 = INK, PlaceholderText = "コードを入力", PlaceholderColor3 = rgb(140, 130, 160), Text = "", Font = JP2, TextScaled = true, ClearTextOnFocus = false }, body)
	corner(box, 10)
	stroke(box, 3)
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, box)
	local cb = button(body, "OK", YELLOW, { Size = UDim2.fromOffset(150, 50), Position = UDim2.new(1, -160, 0, 336) })
	local busy = false
	cb.Activated:Connect(function()
		if busy or box.Text == "" then
			return
		end
		busy = true
		self.ctx.fx:play("click")
		local res = self:_call("redeemCode", box.Text)
		busy = false
		if res and res.ok then
			box.Text = ""
			self.ctx.fx:play("cheer", 1, 0.8)
			if res.kind == "EVENT" then -- 持ち主の ためし：もう一度 入れると もどる
				self.event.test = not self.event.test
				self.event:tick()
				self:notice(self.event.test and "イベントの見た目を試しています" or "イベントの見た目を元に戻しました", Art.Event.otoshi)
				return
			end
			self:notice(res.kind == "GUIDE" and "入りなおすと、はじめての人の流れを試せるよ" or "キャラとアバターが全部使えるようになった！", Art.UI.ic.dna)
		else
			self:notice(res and res.err == "BAD_CODE" and "そのコードは使えないよ" or "読みこみ中… 少し待ってね")
		end
	end)
	self.codeBox = box
end

function UI:setCam3D(on: boolean)
	if self.camBtn then
		self.camBtn.Text = on and "3D" or "横"
		self.camBtn.BackgroundColor3 = on and GREEN or PURPLE
	end
end

function UI:setPets(on: boolean)
	self.petsBtn.Text = on and "表示" or "非表示"
	self.petsBtn.BackgroundColor3 = on and GREEN or GREY
end

function UI:setShake(on: boolean)
	if self.shakeBtn then
		self.shakeBtn.Text = on and "ON" or "OFF"
		self.shakeBtn.BackgroundColor3 = on and GREEN or GREY
	end
end

function UI:setMusic(on: boolean)
	self.musicBtn.Text = on and "ON" or "OFF"
	self.musicBtn.BackgroundColor3 = on and GREEN or GREY
end

----------------------------------------------------------------- あそびかた
function UI:_buildTutorial()
	local win, body, close = Style.window(self.gui, "遊び方", 760, 450, Art.UI.ic.help)
	self.tutWin = win
	local IC = Art.UI.ic
	-- 1ページ = 絵 ＋ 見出し ＋ 「アイコン｜せつめい」の 行
	local pages
	if TOUCH then
		pages = {
			{ img = Art.UI.tutorial[1], head = "当てて%をためろ！", rows = {
				{ Art.Icon.attack, "攻撃を当てると、相手の%がたまる" },
				{ IC.ko, "%が高いほど、遠くまでふっとぶ" },
				{ IC.warn, "自分の%も見ておこう（画面下のカード）" },
			} },
			{ img = Art.UI.tutorial[2], head = "場外へふっとばせ！", rows = {
				{ IC.ko, "ステージの外までふっとばせばKO！" },
				{ IC.flag, "ストック（●）がなくなるとアウト。最後まで残れば勝ち" },
				{ Art.Icon.jump, "落ちたら空中ジャンプ＋上わざでステージに戻ろう" },
			} },
			{ img = Art.UI.tut.move, head = "基本の操作", rows = {
				{ IC.pad, "左スティック … 移動" },
				{ Art.Icon.jump, "ジャンプ（空中でもう1回とべる）" },
				{ Art.Icon.attack, "攻撃 … 連打で3段コンボ" },
				{ Art.Icon.special, "必殺 … キャラごとの技（連打で3段）" },
				{ IC.right, "スティックを上にたおして攻撃・必殺 … 上わざ・復帰" },
			} },
			{ img = Art.UI.tut.smash, head = "スマッシュ攻撃", rows = {
				{ IC.right, "スティックを横・上・下にピッとはじいて…" },
				{ Art.Icon.attack, "すぐ攻撃ボタン！ → スマッシュ" },
				{ IC.ko, "ふつうの攻撃より強くふっとばす。%が高い相手にトドメ！" },
			} },
			{ img = Art.UI.tut.low, head = "下段攻撃", rows = {
				{ IC.right, "スティックを下にたおしたまま攻撃 … しゃがんで足元をねらう" },
				{ Art.Icon.attack, "攻撃は2回、必殺は1回当てると相手が転ぶ" },
				{ IC.ko, "ダメージは小さめ。転んだすきにスマッシュを決めよう！" },
			} },
			{ img = Art.UI.tut.dash, head = "ダッシュ", rows = {
				{ IC.right, "スティックを同じ向きに2回はじくとダッシュ" },
				{ IC.stopwatch, "走っている間はスタミナを使う" },
				{ IC.wait, "スタミナは少し待つと回復する" },
			} },
			{ img = Art.UI.tut.guard, head = "ガード", rows = {
				{ Art.Icon.shield, "スティックを下に長おし … ガード（%がふえない）" },
				{ IC.warn, "ゲージ0でブレイク！奥義はガードできない" },
				{ IC.right, "スティックを下にちょんと … 足場をおりる" },
			} },
			{ img = Art.UI.tut.dive, head = "空中の下わざ", rows = {
				{ Art.Icon.jump, "空中でスティック下＋攻撃 … 下げり（下へたたきおとす）" },
				{ Art.Icon.special, "空中でスティック下＋必殺 … タイプごとの急降下わざ（強い！）" },
			} },
			{ img = Art.UI.tut.ult, head = "奥義ゲージ", rows = {
				{ Art.Icon.burst, "攻撃を当てる・当てられるとゲージがたまる" },
				{ IC.star, "MAXになると奥義ボタンが光る" },
				{ Art.Icon.burst, "押すと時間が止まって大技！一発逆転を狙おう" },
				{ Art.Icon.special, "必殺ボタン長押しでタメ攻撃（一部のキャラ）" },
			} },
		}
	else
		pages = {
			{ img = Art.UI.tutorial[1], head = "当てて%をためろ！", rows = {
				{ Art.Icon.attack, "攻撃を当てると、相手の%がたまる" },
				{ IC.ko, "%が高いほど、遠くまでふっとぶ" },
				{ IC.warn, "自分の%も見ておこう（画面下のカード）" },
			} },
			{ img = Art.UI.tutorial[2], head = "場外へふっとばせ！", rows = {
				{ IC.ko, "ステージの外までふっとばせばKO！" },
				{ IC.flag, "ストック（●）がなくなるとアウト。最後まで残れば勝ち" },
				{ Art.Icon.jump, "落ちたら空中ジャンプ＋上わざでステージに戻ろう" },
			} },
			{ img = Art.UI.tut.move, head = "基本の操作", rows = {
				{ IC.pad, "A / D … 移動　S 長おし … ガード" },
				{ Art.Icon.jump, "Space … ジャンプ（空中でもう1回）" },
				{ Art.Icon.attack, "J・左クリック … 攻撃（連打で3段）" },
				{ Art.Icon.special, "K・右クリック … 必殺（連打で3段）" },
				{ IC.right, "W を押しながら攻撃・必殺 … 上わざ・復帰" },
			} },
			{ img = Art.UI.tut.smash, head = "スマッシュ攻撃", rows = {
				{ IC.right, "A / D / W / S をトンと短く押して…" },
				{ Art.Icon.attack, "すぐ J！ → スマッシュ" },
				{ IC.ko, "ふつうの攻撃より強くふっとばす。%が高い相手にトドメ！" },
			} },
			{ img = Art.UI.tut.low, head = "下段攻撃", rows = {
				{ IC.right, "S を押しながら J / K … しゃがんで足元をねらう" },
				{ Art.Icon.attack, "攻撃は2回、必殺は1回当てると相手が転ぶ" },
				{ IC.ko, "ダメージは小さめ。転んだすきにスマッシュを決めよう！" },
			} },
			{ img = Art.UI.tut.dash, head = "ダッシュ", rows = {
				{ IC.right, "A / D を2回すばやく押すとダッシュ" },
				{ IC.stopwatch, "走っている間はスタミナを使う" },
				{ IC.wait, "スタミナは少し待つと回復する" },
			} },
			{ img = Art.UI.tut.guard, head = "ガード", rows = {
				{ Art.Icon.shield, "S を長おし … ガード（%がふえない）" },
				{ IC.warn, "ゲージ0でブレイク！奥義はガードできない" },
				{ IC.right, "S をちょんと押す … 足場をおりる" },
			} },
			{ img = Art.UI.tut.dive, head = "空中の下わざ", rows = {
				{ Art.Icon.jump, "空中で S ＋ J … 下げり（下へたたきおとす）" },
				{ Art.Icon.special, "空中で S ＋ K … タイプごとの急降下わざ（強い！）" },
			} },
			{ img = Art.UI.tut.ult, head = "奥義ゲージ", rows = {
				{ Art.Icon.burst, "攻撃を当てる・当てられるとゲージがたまる" },
				{ IC.star, "MAXになったら L / Q で奥義！" },
				{ Art.Icon.burst, "時間が止まって大技！一発逆転を狙おう" },
				{ Art.Icon.special, "K を長押しでタメ攻撃（一部のキャラ）" },
			} },
		}
	end
	-- 遊びかたの ながれ（なにを すれば いいか）
	table.insert(pages, { img = Art.UI.tut.flow, head = "遊びかたのながれ", rows = {
		{ IC.vs, "① 「すぐ遊ぶ」や部屋で対戦 → コインとランクポイント" },
		{ IC.story, "② ストーリーで新しいミュータントを仲間に" },
		{ IC.quest, "③ 左のクエストを達成してボーナスコイン" },
		{ IC.medal, "④ レイドやスライム・ラッシュでメダルとコイン" },
		{ IC.dna, "⑤ コインでガチャ、ショップで見た目をきせかえ" },
	} })

	-- 左：絵
	local pic = image(body, "", { Size = UDim2.fromOffset(250, 250), Position = UDim2.fromOffset(4, 10), ScaleType = Enum.ScaleType.Crop, ZIndex = 42 })
	corner(pic, 12)
	stroke(pic, 4)
	local picBg = new("Frame", { Size = UDim2.fromOffset(250, 250), Position = UDim2.fromOffset(4, 10), BackgroundColor3 = rgb(40, 24, 66), ZIndex = 41 }, body)
	corner(picBg, 12)
	-- 右：見出しと 行
	local head = label(body, { Size = UDim2.new(1, -290, 0, 42), Position = UDim2.fromOffset(276, 6), Text = "", TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 1, ZIndex = 42 })
	new("UIStroke", { Thickness = 3, Color = INK }, head)
	local list = new("Frame", { Size = UDim2.new(1, -286, 0, 252), Position = UDim2.fromOffset(274, 54), BackgroundTransparency = 1, ZIndex = 42 }, body)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	local rowsUi = {}
	for k = 1, 5 do
		local r = new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = rgb(36, 22, 60), BackgroundTransparency = 0.15, LayoutOrder = k, ZIndex = 42 }, list)
		corner(r, 10)
		local chip = new("Frame", { Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(4, 3), BackgroundColor3 = rgb(70, 45, 110), ZIndex = 43 }, r)
		corner(chip, 9)
		local ic = image(chip, "", { Size = UDim2.fromOffset(34, 34), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 44 })
		local tx = label(r, { Size = UDim2.new(1, -60, 1, -6), Position = UDim2.fromOffset(52, 3), Text = "", Font = JP2, TextScaled = true, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
		new("UITextSizeConstraint", { MaxTextSize = 21, MinTextSize = 11 }, tx)
		rowsUi[k] = { frame = r, icon = ic, text = tx }
	end
	-- 下：ページの 点 ＋ もどる ＋ つぎへ
	local dots = new("Frame", { Size = UDim2.fromOffset(200, 18), Position = UDim2.new(0, 30, 1, -40), BackgroundTransparency = 1, ZIndex = 42 }, body)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center }, dots)
	local dotUi = {}
	for k = 1, #pages do
		local d = new("Frame", { Size = UDim2.fromOffset(14, 14), BackgroundColor3 = rgb(90, 70, 120), ZIndex = 43 }, dots)
		corner(d, 7)
		dotUi[k] = d
	end
	local backB = button(body, "◀ もどる", GREY, { Size = UDim2.fromOffset(170, 54), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -232, 1, -6), ZIndex = 42 })
	local nextB = button(body, "次へ ▶", GREEN, { Size = UDim2.fromOffset(210, 54), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -6), ZIndex = 42 })
	local i = 1
	local function show()
		local pg = pages[i]
		pic.Image = pg.img
		pic.ScaleType = pg.fit and Enum.ScaleType.Fit or Enum.ScaleType.Crop
		head.Text = pg.head
		for k, ru in rowsUi do
			local row = pg.rows[k]
			ru.frame.Visible = row ~= nil
			if row then
				ru.icon.Image = row[1] or ""
				ru.text.Text = row[2]
			end
		end
		for k, d in dotUi do
			d.BackgroundColor3 = k == i and YELLOW or rgb(90, 70, 120)
			d.Size = k == i and UDim2.fromOffset(22, 14) or UDim2.fromOffset(14, 14)
		end
		backB.Visible = i > 1
		nextB.Text = i < #pages and "次へ ▶" or "すぐ遊ぶ ▶"
	end
	self.tut = { pages = pages, rows = rowsUi, head = head, next = nextB, back = backB, go = function(k: number)
		i = math.clamp(k, 1, #pages)
		show()
	end }
	self.tutShow = function()
		i = 1
		show()
	end
	backB.Activated:Connect(function()
		self.ctx.fx:play("click")
		if i > 1 then
			i -= 1
			show()
		end
	end)
	nextB.Activated:Connect(function()
		self.ctx.fx:play("click")
		if i < #pages then
			i += 1
			show()
		else
			win.Visible = false
			self:_call("tutorialDone")
			self:_syncHud()
			-- はじめての 人は そのまま 1戦目へ
			self:_call("quickPlay", true)
		end
	end)
	close.Activated:Connect(function()
		self:_call("tutorialDone")
	end)
end

function UI:showTutorial()
	self.tutShow()
	self.tutWin.Visible = true
	self.title.Visible = false
end

----------------------------------------------------------------- クエスト・実績（左がわ）
local QuestConfig = require(Shared:WaitForChild("Config"):WaitForChild("QuestConfig"))
local MissionConfig = require(Shared:WaitForChild("Config"):WaitForChild("MissionConfig"))
local KIND_ICON = { Matches = "vs", Wins = "trophy2", KOs = "ko", Story = "story", Jobs = "dna", Farm = "stopwatch", Raid = "warn", All = "gift" }

function UI:_buildQuests()
	local root = new("Frame", { Name = "Quests", Size = UDim2.fromOffset(290, 330), Position = UDim2.fromOffset(12, self.top + 4), BackgroundTransparency = 1 }, self.gui)
	autoScale(root, 760, 0.55, 1)
	self.questRoot = root
	-- たたんだ ときの 小さな ボタン
	local mini = new("ImageButton", { Size = UDim2.fromOffset(78, 74), BackgroundColor3 = rgb(40, 25, 65), AutoButtonColor = true, Visible = false }, root)
	corner(mini, 14)
	stroke(mini, 4)
	image(mini, Art.UI.ic.quest, { Size = UDim2.fromOffset(50, 50), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -6, 0, 4) })
	image(mini, Art.UI.ic.right, { Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 2, 1, -2) })
	local badge = new("Frame", { Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), BackgroundColor3 = RED, Visible = false, ZIndex = 3 }, mini)
	corner(badge, 14)
	stroke(badge, 2)
	local badgeN = label(badge, { Size = UDim2.fromScale(1, 1), Text = "!", Font = EN, ZIndex = 4 })
	-- ひらいた パネル
	local panel = new("Frame", { Size = UDim2.new(1, 0, 1, -60), BackgroundColor3 = Style.PANEL, BackgroundTransparency = 0.08 }, root) -- 下は「対戦」ボタン
	corner(panel, 14)
	stroke(panel, 4)
	local tabs = {}
	local function tab(i: number, img: string, text: string)
		local t = new("TextButton", { Size = UDim2.fromOffset(112, 44), Position = UDim2.fromOffset(8 + (i - 1) * 116, 8), BackgroundColor3 = PURPLE, Text = "", AutoButtonColor = true }, panel)
		corner(t, 10)
		local st = stroke(t, 3)
		image(t, img, { Size = UDim2.fromOffset(38, 38), Position = UDim2.fromOffset(3, 3) })
		label(t, { Size = UDim2.new(1, -48, 1, -12), Position = UDim2.fromOffset(44, 6), Text = text, Font = JP2 })
		tabs[i] = { btn = t, stroke = st }
		return t
	end
	local close = new("ImageButton", { Size = UDim2.fromOffset(44, 44), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), BackgroundColor3 = rgb(30, 18, 48), AutoButtonColor = true }, panel)
	corner(close, 10)
	stroke(close, 3)
	image(close, Art.UI.ic.left, { Size = UDim2.fromOffset(34, 34), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	local list = new("ScrollingFrame", { Size = UDim2.new(1, -12, 1, -66), Position = UDim2.fromOffset(6, 60), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y }, panel)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	self.quest = { root = root, mini = mini, panel = panel, list = list, tabs = tabs, badge = badge, badgeN = badgeN, tab = 1, open = true }
	local function setOpen(on: boolean)
		self.quest.open = on
		panel.Visible = on
		mini.Visible = not on
	end
	self.setQuestOpen = setOpen
	close.Activated:Connect(function()
		self.ctx.fx:play("click")
		setOpen(false)
	end)
	mini.Activated:Connect(function()
		self.ctx.fx:play("click")
		setOpen(true)
	end)
	tab(1, Art.UI.ic.quest, "クエスト").Activated:Connect(function()
		self.ctx.fx:play("click")
		self.quest.tab = 1
		self:refreshQuests()
	end)
	tab(2, Art.UI.ic.medal, "実績").Activated:Connect(function()
		self.ctx.fx:play("click")
		self.quest.tab = 2
		self:refreshQuests()
	end)
	setOpen(not TOUCH)
end

-- daily＝今日のミッション（数えかたと もらいかたが ちがうだけ）
function UI:_questRow(q: any, prof: any, order: number, daily: boolean?)
	local got = (daily and (prof.Mission or {}).Got or not daily and prof.Quests or {})[q.Id] == true
	local have = if daily then MissionConfig.progress(prof, q) else QuestConfig.progress(prof, q.Kind)
	local done = have >= q.Goal
	local fr = new("Frame", { Size = UDim2.new(1, -8, 0, 62), BackgroundColor3 = got and rgb(35, 60, 45) or (done and rgb(70, 50, 20) or Style.ROW), LayoutOrder = order }, self.quest.list)
	corner(fr, 10)
	stroke(fr, 2, done and not got and YELLOW or INK)
	image(fr, Art.UI.ic[KIND_ICON[q.Kind]] or Art.UI.ic.star, { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(4, 8) })
	label(fr, { Size = UDim2.new(1, -142, 0, 24), Position = UDim2.fromOffset(54, 6), Text = daily and Lang.t(q.Name) or Lang.t(q.Label) .. " ×" .. q.Goal, AutoLocalize = false, Font = JP2, TextXAlignment = Enum.TextXAlignment.Left })
	local bar = new("Frame", { Size = UDim2.new(1, -138, 0, 20), Position = UDim2.fromOffset(52, 31) }, fr)
	local fill = new("Frame", { Size = UDim2.fromScale(math.clamp(have / q.Goal, 0, 1), 1), BackgroundColor3 = done and YELLOW or GREEN, BorderSizePixel = 0 }, bar)
	Style.gauge(bar, 20, { fill })
	label(fr, { Size = UDim2.fromOffset(80, 14), Position = UDim2.new(1, -168, 0, 48), Text = ("%d / %d"):format(math.min(have, q.Goal), q.Goal), Font = EN, TextXAlignment = Enum.TextXAlignment.Right })
	if got then
		image(fr, Art.UI.ic.check, { Size = UDim2.fromOffset(40, 40), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -24, 0.5, 0) })
	elseif done then
		local b = button(fr, "もらう", GREEN, { Size = UDim2.fromOffset(80, 46), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0) })
		b.Activated:Connect(function()
			self.ctx.fx:play("click")
			self:_call(daily and "claimDaily" or "claimQuest", q.Id)
		end)
	else
		local rw = new("Frame", { Size = UDim2.fromOffset(78, 46), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), BackgroundTransparency = 1 }, fr)
		image(rw, Art.UI.ic.coins, { Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(0, 6) })
		label(rw, { Size = UDim2.new(1, -36, 0, 26), Position = UDim2.fromOffset(36, 10), Text = tostring(q.Reward), Font = EN, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Left })
	end
	return done and not got
end

function UI:refreshQuests()
	local Q = self.quest
	if not Q then
		return
	end
	local prof = (self.ctx.state and self.ctx.state.profile) or {}
	for _, c in Q.list:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	for i, t in Q.tabs do
		t.stroke.Color = i == Q.tab and YELLOW or INK
		t.btn.BackgroundColor3 = i == Q.tab and rgb(110, 50, 170) or rgb(50, 30, 80)
	end
	local ready = 0
	-- 今日の ぶん：ログインボーナスと ミッション（クエストの 上）
	local mission = prof.Mission
	if mission and Q.tab == 1 then
		self.daily:row(Q.list, -10)
		for i, m in MissionConfig.today(mission.Day) do
			self:_questRow(m, prof, i - 9, true)
		end
	end
	if Q.tab == 1 then
		for i, q in QuestConfig.current(prof) do
			if self:_questRow(q, prof, i) then
				ready += 1
			end
		end
	else
		for i, q in QuestConfig.List do
			local got = (prof.Quests or {})[q.Id] == true
			-- 実績は もらった ものを 下へ
			if self:_questRow(q, prof, (got and 100 or 0) + i) then
				ready += 1
			end
		end
	end
	if Q.tab == 2 then
		ready = 0
		for _, q in QuestConfig.current(prof) do
			if QuestConfig.progress(prof, q.Kind) >= q.Goal then
				ready += 1
			end
		end
	end
	if mission then
		local _, can = MissionConfig.login(prof)
		ready += can and 1 or 0
		for _, m in MissionConfig.today(mission.Day) do
			if not mission.Got[m.Id] and MissionConfig.progress(prof, m) >= m.Goal then
				ready += 1
			end
		end
	end
	Q.badge.Visible = ready > 0
	Q.badgeN.Text = tostring(ready)
end

----------------------------------------------------------------- エモート（ちょうはつ・スタンプ）
local EmoteConfig = require(Shared:WaitForChild("Config"):WaitForChild("EmoteConfig"))
local function emoteIcon(e: any): string
	if e.Pose == "sig" then
		return Art.UI.ic.medal
	end
	return (Art.Stamp and e.Icon and Art.Stamp[e.Icon]) or Art.UI.ic.star
end

function UI:_buildEmotes()
	-- ひらく ボタン
	local holder = self.touchHolder
	local btn
	if holder then
		btn = new("ImageButton", { Size = UDim2.fromOffset(60, 60), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(30, 200), BackgroundTransparency = 1, Image = Art.UI.part.stampbtn, AutoButtonColor = true, ZIndex = 5 }, holder)
	else
		btn = new("ImageButton", { Size = UDim2.fromOffset(62, 62), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -150, 1, -20), BackgroundTransparency = 1, Image = Art.UI.part.stampbtn, AutoButtonColor = true, ZIndex = 5 }, self.gui)
		autoScale(btn, 700, 0.6, 1)
		local key = new("Frame", { Size = UDim2.fromOffset(24, 24), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 1, -4), BackgroundColor3 = INK, ZIndex = 7 }, btn)
		corner(key, 6)
		label(key, { Size = UDim2.fromScale(1, 1), Text = "T", Font = EN, ZIndex = 8 })
	end
	self.emoteBtn = btn
	-- えらぶ パネル
	local pan = new("Frame", { Size = UDim2.fromOffset(430, 300), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), BackgroundColor3 = rgb(22, 28, 46), Visible = false, ZIndex = 60 }, self.gui)
	corner(pan, 14)
	stroke(pan, 4)
	autoScale(pan, 700, 0.6, 1)
	label(pan, { Size = UDim2.new(1, -70, 0, 32), Position = UDim2.fromOffset(12, 6), Text = "エモート", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 61 })
	local x = Style.closeButton(pan, { Size = UDim2.fromOffset(52, 52), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, -4), ZIndex = 62 })
	x.Activated:Connect(function()
		pan.Visible = false
	end)
	local grid = new("Frame", { Size = UDim2.new(1, -16, 1, -52), Position = UDim2.fromOffset(8, 46), BackgroundTransparency = 1, ZIndex = 61 }, pan)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(98, 76), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, e in EmoteConfig.List do
		local b = new("TextButton", { BackgroundColor3 = rgb(40, 50, 76), Text = "", AutoButtonColor = true, LayoutOrder = i, ZIndex = 62 }, grid)
		corner(b, 10)
		stroke(b, 2)
		image(b, emoteIcon(e), { Size = UDim2.fromOffset(50, 50), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 1), ZIndex = 63 })
		label(b, { Size = UDim2.new(1, -6, 0, 22), Position = UDim2.new(0, 3, 1, -25), Text = e.Name, Font = JP2, ZIndex = 63 })
		b.Activated:Connect(function()
			pan.Visible = false
			self:_call("emote", e.Id)
		end)
	end
	self.emotePanel = pan
	local function toggle()
		self.ctx.fx:play("click")
		pan.Visible = not pan.Visible
	end
	btn.Activated:Connect(toggle)
	UserInputService.InputBegan:Connect(function(io, gp)
		if not gp and io.KeyCode == Enum.KeyCode.T then
			toggle()
		end
	end)
end

-- 頭の 上に スタンプ
function UI:showStamp(model: Model?, id: string)
	local e = EmoteConfig.get(id)
	local head = model and (model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")) :: BasePart?
	if not e or not head then
		return
	end
	local old = head:FindFirstChild("HA_Stamp")
	if old then
		old:Destroy()
	end
	-- 白ふち ステッカー：絵と 文字の 白い おびが くっついて 1まいに 見える。大きさは スタッド（はなれると 小さく）
	local bb = new("BillboardGui", { Name = "HA_Stamp", Size = UDim2.fromScale(3.6, 3.6), StudsOffsetWorldSpace = Vector3.new(0, 3.6, 0), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 300 }, head)
	local box = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, bb)
	local sc = new("UIScale", { Scale = 0.2 }, box)
	box.Rotation = (#e.Id % 2 == 0) and -4 or 4
	image(box, emoteIcon(e), { Name = "Icon", Size = UDim2.fromScale(0.84, 0.84), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, -0.02), ZIndex = 2 })
	local w = math.clamp(0.22 + 0.12 * (utf8.len(e.Name) or 4), 0.5, 0.98)
	local sh = new("Frame", { Size = UDim2.fromScale(w, 0.27), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.51, 1.02), BackgroundColor3 = rgb(20, 10, 40), BackgroundTransparency = 0.55, ZIndex = 1 }, box)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, sh)
	local pill = new("Frame", { Name = "Pill", Size = UDim2.fromScale(w, 0.27), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.99), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 3 }, box)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, pill)
	local t = label(pill, { Size = UDim2.fromScale(0.86, 0.78), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Text = e.Name, TextColor3 = e.Color or INK, TextStrokeTransparency = 1, ZIndex = 4 })
	t.Name = "Text"
	TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(2.2, function()
		if bb.Parent then
			TweenService:Create(sc, TweenInfo.new(0.15), { Scale = 0 }):Play()
			task.delay(0.16, function()
				bb:Destroy()
			end)
		end
	end)
end

----------------------------------------------------------------- ストーリー
local StoryConfig = require(Shared:WaitForChild("Config"):WaitForChild("StoryConfig"))
local SPEAKER_ALIAS = { ["マグネ"] = "magnet" }

-- 話している 人の アイコン
local function chapterIcon(id: string): string
	local c = StoryConfig.get(id)
	return c and c.Skin and Art.SkinFace[c.Skin] or Art.Type[StoryConfig.job(id)] or ""
end
local function speakerIcon(who: string, chapter: string): string
	local boss = BossConfig.byName(who)
	if boss then
		return boss.Face
	end
	if who == "あなた" then
		return chapterIcon(chapter)
	end
	if string.find(who, "Dr", 1, true) then
		return Art.Icon.bot
	end
	for _, j in JobConfig.List do
		if string.find(who, j.Name, 1, true) then
			return Art.Type[j.Id] or ""
		end
	end
	for k, id in SPEAKER_ALIAS do
		if string.find(who, k, 1, true) then
			return Art.Type[id] or ""
		end
	end
	return Art.UI.ic.help
end

function UI:_buildStory()
	local win, body = Style.window(self.gui, "ストーリー", 800, 460, Art.UI.ic.story)
	self.storyWin = win
	self.story = {}
	-- 見やすいように 落ちついた 暗い 背景
	local back = image(body, Art.UI.storyBg, { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop, BackgroundColor3 = rgb(24, 14, 42), BackgroundTransparency = 0, ZIndex = 41 })
	corner(back, 12)
	stroke(back, 3)
	-- 左：ミュータントの えらび
	local tabs = new("ScrollingFrame", { Size = UDim2.new(0, 210, 1, -16), Position = UDim2.fromOffset(4, 8), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, ScrollBarImageColor3 = YELLOW, ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 42 }, body)
	new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, tabs)
	-- わくの 線が 切れない ように
	new("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 10) }, tabs)
	self.storyTabList = tabs
	self.storyTabs = {}
	for i, c in StoryConfig.List do
		local jc = JobConfig.get(StoryConfig.job(c.Id))
		local t = new("TextButton", { Size = UDim2.new(1, 0, 0, 80), Visible = not c.Gacha, BackgroundColor3 = c.Season and rgb(30, 56, 118) or jc and jc.Color:Lerp(Color3.new(0, 0, 0), 0.5) or PURPLE, Text = "", AutoButtonColor = true, LayoutOrder = c.Season and 0 or i, ZIndex = 43 }, tabs)
		corner(t, 12)
		local st = stroke(t, 3)
		local ti = image(t, chapterIcon(c.Id), { Size = UDim2.fromOffset(60, 60), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), ZIndex = 44 })
		label(t, { Size = UDim2.new(1, -76, 0, 30), Position = UDim2.fromOffset(70, 8), Text = c.Title, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44 })
		local prog = label(t, { Size = UDim2.new(1, -76, 0, 22), Position = UDim2.fromOffset(70, 38), Text = "", Font = JP2, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44 })
		-- 進みぐあいの バー
		local bar = new("Frame", { Size = UDim2.new(1, -76, 0, 18), Position = UDim2.fromOffset(68, 59), ZIndex = 44 }, t)
		local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GREEN, BorderSizePixel = 0, ZIndex = 45 }, bar)
		Style.gauge(bar, 18, { fill })
		t.Activated:Connect(function()
			if not self:_chapterOpen(c.Id) then
				self.ctx.fx:play("click", 0.7)
				self:notice(Lang.f("カギつき！ 開け方：%s", Lang.t(jc and jc.Unlock or "")), Art.UI.ic.lock)
				return
			end
			self.ctx.fx:play("click")
			self.storySel = nil
			self:_showChapter(c.Id)
		end)
		if c.Season then
			-- シーズンの 章：左上に 小さな 札
			local tg = label(t, { Name = "Limited", Size = UDim2.fromOffset(50, 20), Position = UDim2.fromOffset(4, 2), Text = "限定", BackgroundTransparency = 0, BackgroundColor3 = Style.RED, ZIndex = 46 })
			corner(tg, 6)
		elseif c.Gacha then
			-- ガチャの 目玉キャラの 章
			local star = label(t, { Size = UDim2.fromOffset(44, 20), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Text = "★5", Font = EN, TextColor3 = YELLOW, Rotation = 8, ZIndex = 46 })
			star.TextStrokeTransparency = 0
		end
		local lock = image(t, Art.UI.ic.lock, { Name = "Lock", Size = UDim2.fromOffset(30, 30), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 36, 0.5, 0), Visible = false, ZIndex = 46 })
		self.storyTabs[c.Id] = { btn = t, stroke = st, prog = prog, fill = fill, bar = bar, img = ti, lock = lock, col = t.BackgroundColor3, gacha = c.Gacha or c.Season, max = #c.Stages }
	end
	-- 右：章の なまえ
	local right = new("Frame", { Size = UDim2.new(1, -226, 1, -16), Position = UDim2.fromOffset(218, 8), BackgroundTransparency = 1, ZIndex = 42 }, body)
	self.storyDiff = 1
	self.storyDiffBar = self:_diffBar(right, { Size = UDim2.new(1, -8, 0, 38), Position = UDim2.fromOffset(4, 32), ZIndex = 43 }, 44, function(d)
		self.storyDiff = d
		self.storyDiffBar.set(d)
		self.storyProg = self.storyProgs[d]
		self.storySel = nil
		self:setStory(self.storyProgs[1])
		self:_showChapter(self.storyChapter)
	end)
	self.storyDiffBar.set(1)
	self.storyHead = label(right, { Size = UDim2.new(1, -10, 0, 28), Position = UDim2.fromOffset(5, 0), Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
	self.storySub = label(right, { Size = UDim2.new(1, -10, 0, 20), Position = UDim2.fromOffset(5, 73), Text = "", Font = JP2, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
	-- ステージの ならび（まっすぐ 1列）
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 110), Position = UDim2.fromOffset(0, 92), BackgroundTransparency = 1, ZIndex = 42 }, right)
	local rail = new("Frame", { Size = UDim2.new(0.86, 0, 0, 10), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 40), BackgroundColor3 = rgb(60, 50, 80), BorderSizePixel = 0, ZIndex = 42 }, row)
	corner(rail, 5)
	local railFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GREEN, BorderSizePixel = 0, ZIndex = 42 }, rail)
	corner(railFill, 5)
	self.storyRail = railFill
	self.storyNodes = {}
	for i = 1, 7 do
		local x = 0.07 + (i - 1) * (0.86 / 6)
		local n = new("TextButton", { Size = UDim2.fromOffset(62, 62), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(x, 0, 0, 40), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 44 }, row)
		corner(n, 40)
		local st = stroke(n, 4, YELLOW)
		local pic = image(n, Art.UI.part.node[3], { Size = UDim2.fromScale(1.17, 1.17), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 44 })
		local num = label(n, { Size = UDim2.fromScale(0.54, 0.54), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Text = tostring(i), Font = EN, ZIndex = 45 })
		local mark = image(n, Art.UI.ic.check, { Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.86, 0.14), ZIndex = 46, Visible = false })
		-- なかまが ふえる ステージは 下に しるし
		local rw = new("Frame", { Size = UDim2.fromOffset(74, 27), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(x, 0, 0, 83), BackgroundColor3 = rgb(70, 30, 110), Visible = false, ZIndex = 43 }, row)
		corner(rw, 8)
		stroke(rw, 2, YELLOW)
		local rwImg = image(rw, "", { Size = UDim2.fromOffset(25, 25), Position = UDim2.fromOffset(4, 1), ZIndex = 44 })
		local rwText = label(rw, { Size = UDim2.new(1, -36, 1, -6), Position = UDim2.fromOffset(33, 3), Text = "仲間", Font = JP2, TextColor3 = YELLOW, ZIndex = 44 })
		n.Activated:Connect(function()
			self:_selectStage(i)
		end)
		local sf = new("Frame", { Size = UDim2.fromOffset(74, 26), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -17), BackgroundTransparency = 1, ZIndex = 46 }, n)
		local star = {}
		for k = 1, 3 do
			star[k] = image(sf, Art.UI.res.slot, { Size = UDim2.fromOffset(25, 24), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(37 + (k - 2) * 22, k == 2 and 14 or 9), ZIndex = 47 })
		end
		self.storyNodes[i] = { stars = sf, star = star, btn = n, pic = pic, stroke = st, num = num, mark = mark, rw = rw, rwImg = rwImg, rwText = rwText }
	end
	-- えらんだ ステージの くわしい 情報
	local info = new("Frame", { Size = UDim2.new(1, -8, 0, 164), Position = UDim2.new(0, 4, 1, -166), BackgroundColor3 = rgb(14, 8, 26), BackgroundTransparency = 0.1, ZIndex = 42 }, right)
	Style.box(info)
	self.storyStageName = label(info, { Size = UDim2.new(1, -24, 0, 34), Position = UDim2.fromOffset(12, 10), Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
	label(info, { Size = UDim2.fromOffset(70, 24), Position = UDim2.fromOffset(12, 46), Text = "敵", Font = JP2, TextColor3 = rgb(255, 150, 150), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
	local foes = new("Frame", { Size = UDim2.new(1, -260, 0, 50), Position = UDim2.fromOffset(12, 72), BackgroundTransparency = 1, ZIndex = 43 }, info)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, foes)
	self.storyFoes = foes
	self.storyReward = label(info, { Size = UDim2.new(1, -260, 0, 26), Position = UDim2.new(0, 12, 1, -36), Text = "", Font = JP2, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
	local go = button(info, "スタート！", GREEN, { Size = UDim2.fromOffset(220, 64), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14), ZIndex = 44 })
	Style.icon(go, Art.UI.ic.start)
	go.Activated:Connect(function()
		self:_pickStage(self.storySel or 1)
	end)
	self.storyGo = go

	-- かいわの パネル（画面の 下）
	local talk = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 70 }, self.gui)
	Style.bleed(talk)
	-- 画面 ぜんたいに その 編の イラスト（ロビーを かくして 物語の 場面に）
	local scene = image(talk, "", { Name = "SceneBg", Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop, ImageColor3 = rgb(200, 190, 215), Visible = false, ZIndex = 70 })
	Style.wide(scene)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.55, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(1, rgb(90, 80, 110)) }) }, scene)
	local panel = new("Frame", { Size = UDim2.fromOffset(820, 200), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -20), BackgroundColor3 = Style.PANEL, ZIndex = 71 }, talk)
	corner(panel, 16)
	stroke(panel, 5)
	Style.panelBg(panel, 70)
	-- その 編の キービジュアルを 背景に（文字が 読めるよう 暗く、右へ いくほど うすく）
	local tbg = image(panel, "", { Name = "StoryBg", Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop, ImageColor3 = rgb(130, 118, 150), Visible = false, ZIndex = 71 })
	corner(tbg, 16)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.35, 0.3), NumberSequenceKeypoint.new(1, 0.62) }) }, tbg)
	autoScale(panel, 560, 0.45, 1.1)
	local face = new("Frame", { Size = UDim2.fromOffset(150, 150), Position = UDim2.fromOffset(18, 24), BackgroundColor3 = rgb(30, 15, 50), ZIndex = 72 }, panel)
	corner(face, 75)
	stroke(face, 4)
	local faceImg = image(face, "", { Size = UDim2.fromScale(0.86, 0.86), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 73 })
	local nameTag = image(panel, Art.UI.btn.yellow, { Size = UDim2.fromOffset(230, 48), Position = UDim2.fromOffset(170, -24), ScaleType = Enum.ScaleType.Stretch, ZIndex = 73 })
	local who = label(nameTag, { Size = UDim2.new(1, -30, 1, -14), Position = UDim2.fromOffset(15, 6), Text = "", TextColor3 = INK, TextStrokeTransparency = 1, ZIndex = 74 })
	local text = label(panel, { Size = UDim2.new(1, -210, 1, -70), Position = UDim2.fromOffset(190, 32), Text = "", TextScaled = false, TextSize = 28, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Font = Style.JP, ZIndex = 72 })
	local next = label(panel, { Size = UDim2.fromOffset(200, 26), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -10), Text = "タップで次へ ▶", Font = JP2, TextColor3 = YELLOW, ZIndex = 72 })
	local go = button(panel, "戦う！", GREEN, { Size = UDim2.fromOffset(220, 56), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -12), Visible = false, ZIndex = 74 })
	Style.icon(go, Art.UI.ic.start)
	local quit = button(panel, "やめる", GREY, { Size = UDim2.fromOffset(150, 56), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -250, 1, -12), Visible = false, ZIndex = 74 })
	self.talk = { root = talk, face = faceImg, who = who, text = text, next = next, go = go, quit = quit, bg = tbg, scene = scene }
	talk.Activated:Connect(function()
		self:_talkNext()
	end)
	go.Activated:Connect(function()
		self.ctx.fx:play("click")
		local t = self.talkState
		-- 絵を 出したまま ロード画面へ（ロビーや 空っぽの 会場が 一瞬 見えない ように）
		if t and t.cover then
			self:transitionCover(t.cover, t.chapter)
		end
		talk.Visible = false
		if t and t.onGo then
			t.onGo()
		end
	end)
	quit.Activated:Connect(function()
		self.ctx.fx:play("click")
		talk.Visible = false
		local t = self.talkState
		if t and t.onQuit then
			t.onQuit()
		end
	end)

	-- なかまが ふえた！
	local un = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10, 5, 20), BackgroundTransparency = 0.25, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 80 }, self.gui)
	Style.bleed(un)
	local card = new("Frame", { Size = UDim2.fromOffset(420, 360), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 81 }, un)
	local usc = autoScale(card, 480, 0.5, 1.2)
	local rays = image(card, Art.UI.ic.star, { Size = UDim2.fromOffset(520, 520), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), ImageTransparency = 0.3, ZIndex = 81 })
	local uimg = image(card, "", { Size = UDim2.fromOffset(320, 320), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), ZIndex = 83 })
	local head = label(card, { Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, -30), Text = "NEW MUTANT!", Font = EN, TextColor3 = YELLOW, Rotation = -4, ZIndex = 84, TextStrokeTransparency = 1 })
	new("UIStroke", { Thickness = 5, Color = INK }, head)
	local uname = label(card, { Size = UDim2.new(1, 0, 0, 48), Position = UDim2.new(0, 0, 0.66, 0), Text = "", ZIndex = 84 })
	local udesc = label(card, { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 0.66, 52), Text = "", Font = JP2, ZIndex = 84 })
	local ubtn = button(card, "タイプを見る", PURPLE, { Size = UDim2.fromOffset(240, 56), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 10), ZIndex = 84 })
	self.unlockUi = { root = un, img = uimg, name = uname, desc = udesc, rays = rays, scale = usc }
	ubtn.Activated:Connect(function()
		self.ctx.fx:play("click")
		un.Visible = false
		self:open(self.typeWin)
	end)
	un.Activated:Connect(function()
		un.Visible = false
	end)
	RunService.RenderStepped:Connect(function(dt)
		if un.Visible then
			rays.Rotation += dt * 30
		end
	end)
	self.storyChapter = StoryConfig.List[1].Id
	self.storyProgs = { {}, {}, {} }
	self.storyProg = self.storyProgs[1]
end

function UI:setStory(prog: { [string]: number }, hard: { [string]: number }?, vh: { [string]: number }?)
	local P = self.storyProgs
	P[1], P[2], P[3] = prog or P[1], hard or P[2], vh or P[3]
	self.storyProg = P[self.storyDiff]
	self:_storyTabState()
	if self.storyWin and self.storyWin.Visible then
		self:_showChapter(self.storyChapter)
	end
end

function UI:_chapterOpen(id: string): boolean
	return StoryConfig.canPlay(StoryConfig.get(id), self.ownedJobs or {})
end

-- 左の 章の ならび：進みぐあいと カギ（★5の 章は もって いない あいだ 出さない）
function UI:_storyTabState()
	for id, t in self.storyTabs or {} do
		local open = self:_chapterOpen(id)
		local d = self.storyProg[id] or 0
		t.btn.Visible = open or not t.gacha
		t.prog.Text = open and Lang.f("クリア %d / %d", d, t.max) or "仲間にすると遊べる"
		t.prog.TextColor3 = open and YELLOW or rgb(190, 180, 210)
		t.fill.Size = UDim2.fromScale(d / t.max, 1)
		t.bar.Visible = open
		t.lock.Visible = not open
		t.img.ImageColor3 = open and Color3.new(1, 1, 1) or rgb(70, 62, 88)
		t.btn.BackgroundColor3 = open and t.col or rgb(38, 30, 54)
	end
end

function UI:openStory()
	self.storySel = nil
	self:_storyTabState()
	if not self:_chapterOpen(self.storyChapter) then
		self.storyChapter = StoryConfig.List[1].Id
	end
	self:open(self.storyWin)
	local want = self.storyChapter or self.ctx.state.job
	if not self:_chapterOpen(want) then
		want = StoryConfig.List[1].Id
	end
	self:_showChapter(want)
end

-- その 章の 絵を さきに 読みこむ（会話・ロード画面が からっぽに ならない ように）
function UI:_preloadStory(id: string)
	self.storyPre = self.storyPre or {}
	if self.storyPre[id] or not Art.Story[id] then
		return
	end
	self.storyPre[id] = true
	task.spawn(function()
		local im = Instance.new("ImageLabel")
		im.Image = Art.Story[id]
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync({ im })
		end)
		im:Destroy()
	end)
end

function UI:_showChapter(id: string)
	local c = StoryConfig.get(id) or StoryConfig.List[1]
	self.storyChapter = c.Id
	self:_preloadStory(c.Id)
	local done = self.storyProg[c.Id] or 0
	for cid, t in self.storyTabs do
		Style.mark(t.btn, cid == c.Id, 36, 4)
	end
	self.storyHead.Text = c.Title .. "「" .. c.Sub .. "」"
	local names = {}
	for at, jid in c.Unlock do
		local jc = JobConfig.get(jid)
		names[at] = jc and jc.Name or jid
	end
	if c.Season then
		self.storySub.Text = "期間限定！ 誰でも月影の忍で遊べる。クリアでダイヤとパスのポイント"
	elseif c.Gacha then
		local b = c.Bonus or {}
		self.storySub.Text = Lang.f("★5キャラの特別ストーリー！ ステージ3と7で ダイヤ +%d / +%d", b[3] or 0, b[7] or 0)
	elseif c.Own then
		local b = c.Bonus or {}
		self.storySub.Text = Lang.f("仲間のストーリー！ ステージ3と7で ダイヤ +%d / +%d", b[3] or 0, b[7] or 0)
	else
		self.storySub.Text = Lang.f("ステージ3で%s、ステージ7で%sが仲間になる！", names[3] or "?", names[7] or "?")
	end
	local N = #c.Stages
	self.storyRail.Size = UDim2.fromScale(math.clamp(done / (N - 1), 0, 1), 1)
	for i = 1, 7 do
		local n = self.storyNodes[i]
		n.btn.Visible = i <= N
		if i > N then
			n.rw.Visible = false
			continue
		end
		local x = 0.07 + (i - 1) * (0.86 / (N - 1))
		n.btn.Position = UDim2.new(x, 0, 0, 40)
		n.rw.Position = UDim2.new(x, 0, 0, 83)
		local cleared = i <= done
		local open = self:_stageOpen(c.Id, i)
		n.pic.Image = Art.UI.part.node[cleared and 1 or (open and 2 or 3)]
		n.mark.Visible = false
		local got = cleared and self:_starsOf(c.Id, i) or 0
		n.stars.Visible = open
		for k, si in n.star do
			si.Image = k <= got and Art.UI.res.star or Art.UI.res.slot
		end
		n.num.TextTransparency = open and 0 or 0.55
		local u = c.Unlock[i]
		local bonus = c.Bonus and c.Bonus[i]
		n.rw.Visible = self.storyDiff == 1 and (u ~= nil or bonus ~= nil)
		if u then
			n.rwImg.Image = Art.Type[u] or ""
			n.rwImg.ImageColor3 = cleared and Color3.new(1, 1, 1) or rgb(40, 35, 55)
			n.rwText.Text = "仲間"
		elseif bonus then
			n.rwImg.Image = Art.Dia.one
			n.rwImg.ImageColor3 = cleared and rgb(120, 110, 140) or Color3.new(1, 1, 1)
			n.rwText.Text = "+" .. bonus
		end
	end
	self:_selectStage(math.min(self.storySel or done + 1, N), true)
end

-- ステージを えらぶ（下の 情報を かえる）
function UI:_selectStage(i: number, quiet: boolean?)
	local c = StoryConfig.get(self.storyChapter)
	if not c then
		return
	end
	if not quiet then
		self.ctx.fx:play("click")
	end
	self.storySel = i
	local done = self.storyProg[c.Id] or 0
	local open = self:_stageOpen(c.Id, i)
	for k, n in self.storyNodes do
		n.stroke.Enabled = k == i
		n.btn.Size = k == i and UDim2.fromOffset(72, 72) or UDim2.fromOffset(62, 62)
	end
	local st = c.Stages[i]
	self.storyStageName.Text = Lang.f("ステージ %d 「%s」", i, st.Title)
	for _, ch in self.storyFoes:GetChildren() do
		if ch:IsA("GuiObject") then
			ch:Destroy()
		end
	end
	for k, fo in st.Foes do
		local box = new("Frame", { Size = UDim2.fromOffset(fo.Boss and 60 or 52, fo.Boss and 60 or 52), BackgroundColor3 = fo.Boss and rgb(150, 30, 50) or rgb(50, 40, 70), LayoutOrder = k, ZIndex = 44 }, self.storyFoes)
		corner(box, 28)
		stroke(box, fo.Boss and 3 or 2, fo.Boss and YELLOW or INK)
		corner(image(box, foeFace(fo), { Size = UDim2.fromScale(0.96, 0.96), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 45 }), 28)
		if fo.Boss then
			label(box, { Size = UDim2.fromOffset(56, 18), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -19), Text = "BOSS", Font = EN, TextColor3 = YELLOW, ZIndex = 46 })
		end
	end
	local u = c.Unlock[i]
	local uj = u and JobConfig.get(u)
	if i <= done then
		self.storyReward.Text = "クリア済み（もう一度遊べるよ）"
	elseif self.storyDiff > 1 then
		self.storyReward.Text = Lang.f("初めてのクリアで ダイヤ +%d", DiffConfig.get(self.storyDiff).Story.First)
	elseif uj then
		self.storyReward.Text = Lang.f("クリアで%sが仲間に！", uj.Name)
	elseif c.Bonus and c.Bonus[i] then
		self.storyReward.Text = Lang.f("クリアでボーナス ダイヤ +%d！", c.Bonus[i] + StoryConfig.Reward.First)
	else
		self.storyReward.Text = Lang.f("初めてのクリアで ダイヤ +%d", StoryConfig.Reward.First)
	end
	self.storyGo.Visible = open
	if not open then
		self.storyReward.Text = self:_lockText(c.Id, i)
	end
end

-- ステージの 星（きろくが ない むかしの クリアは 1つ）
function UI:_starsOf(chapter: string, i: number): number
	local p = self.ctx.state.profile or {}
	local s = (p.Stars or {})[chapter .. self.storyDiff] or ""
	return math.max(1, tonumber(string.sub(s, i, i)) or 0)
end

function UI:_stageOpen(chapter: string, i: number): boolean
	local P = self.storyProgs
	return DiffConfig.storyOpen({ Story = P[1], StoryHard = P[2], StoryVH = P[3] }, self.storyDiff, chapter, i)
end

-- なぜ まだ あそべないか
function UI:_lockText(chapter: string, i: number): string
	local d = self.storyDiff
	if d > 1 and (self.storyProgs[d - 1][chapter] or 0) < i then
		return Lang.f("先に「%s」でこのステージをクリアしよう", Lang.t(DiffConfig.get(d - 1).Name))
	end
	return Lang.t("前のステージをクリアしよう")
end

function UI:_pickStage(i: number)
	local c = StoryConfig.get(self.storyChapter)
	if not c then
		return
	end
	if not self:_stageOpen(c.Id, i) then
		self.ctx.fx:play("click", 0.7)
		self:notice(self:_lockText(c.Id, i), Art.UI.ic.warn)
		return
	end
	self.ctx.fx:play("click")
	local st = c.Stages[i]
	self.storyWin.Visible = false
	self:talkShow(c.Id, ("%d. %s"):format(i, st.Title), st.Lines, true, function()
		self:_call("storyStart", c.Id, i, self.storyDiff)
	end, function()
		self:openStory()
	end)
	if self.talkState then
		-- サーバーの 試合名と 同じ 書き方（Lang.name で 同じ 訳に なる）
		self.talkState.cover = ("%s %d. %s"):format(c.Title, i, st.Title)
	end
end

-- かいわを 出す（withFight … さいごに たたかう ボタン）
function UI:talkShow(chapter: string, title: string?, lines: { any }, withFight: boolean, onGo: (() -> ())?, onQuit: (() -> ())?)
	self.talkState = { chapter = chapter, lines = lines, i = 0, fight = withFight, onGo = onGo, onQuit = onQuit, title = title }
	self.talk.root.Visible = true
	local art = Art.Story[chapter]
	-- 画面 ぜんたいに 絵を 出すので、まどの 中は 暗い むじ（絵が 二重に ならない）
	self.talk.scene.Image = art or ""
	self.talk.scene.Visible = art ~= nil
	self.talk.bg.Visible = false
	if title then
		self:bigText(title, YELLOW, 1.2)
	end
	self:_talkNext()
end

function UI:_talkNext()
	local t = self.talkState
	if not t then
		return
	end
	local T = self.talk
	if t.typing then
		-- 文字の とちゅうなら ぜんぶ 出す
		t.typing = false
		T.text.MaxVisibleGraphemes = -1
		return
	end
	if t.i >= #t.lines then
		if not t.fight then
			T.root.Visible = false
			if t.onGo then
				t.onGo()
			end
		end
		return
	end
	t.i += 1
	local ln = t.lines[t.i]
	T.who.Text = ln.Who
	T.face.Image = speakerIcon(ln.Who, t.chapter)
	T.text.Text = ln.Text
	local last = t.i >= #t.lines
	T.next.Visible = not (last and t.fight)
	T.go.Visible = last and t.fight
	T.quit.Visible = last and t.fight
	self.ctx.fx:play("click", 1.3, 0.3)
	-- 1文字ずつ
	t.typing = true
	local n = utf8.len(Lang.t(ln.Text)) or 0
	T.text.MaxVisibleGraphemes = 0
	task.spawn(function()
		for k = 1, n do
			if not t.typing or self.talkState ~= t then
				break
			end
			T.text.MaxVisibleGraphemes = k
			task.wait(0.025)
		end
		if self.talkState == t then
			t.typing = false
			T.text.MaxVisibleGraphemes = -1
		end
	end)
end

-- ストーリーの しあいの あと
function UI:storyAfter(r: any)
	local c = StoryConfig.get(r.chapter)
	if not c then
		return
	end
	if r.won then
		local lines = { { Who = "あなた", Text = Lang.f("ステージ %s クリア！", tostring(r.stage)) } }
		local who, said = string.match(r.line or "", "^(.-)「(.*)」$")
		if who and said then
			table.insert(lines, { Who = who, Text = said })
		elseif r.line and r.line ~= "" then
			table.insert(lines, { Who = "あなた", Text = r.line })
		end
		-- コインは クリア画面で 出しているので、ここでは くりかえさない
		self:talkShow(c.Id, nil, lines, false, function()
			if r.unlock then
				self:showUnlock(r.unlock)
			elseif self.guide:active() then
				self:_syncHud() -- つぎの 案内を 出す（ストーリーの まどは ひらかない）
			else
				self:openStory()
			end
		end)
	else
		self:talkShow(c.Id, nil, { { Who = "あなた", Text = "くっ…負けた。でも次は勝つ！ もう一回挑もう！" } }, false, function()
			self:openStory()
		end)
	end
end

-- けっかの「次へ」：ここで はじめて ロビーへ もどり、おはなしの つづきへ
function UI:_storyNext()
	local d = self.storyResData
	self.res:hide()
	self:_call("resultsOk")
	self.storyResData = nil
	if d then
		self:storyAfter(d)
	end
end

-- おなじ ステージを もう一度（ロビーに もどってから すぐ はじめる）
function UI:_storyAgain(chapter: string, stage: number)
	local diff = self.storyDiff
	self.storyResData = nil
	self:_call("resultsOk")
	task.spawn(function()
		for _ = 1, 60 do
			if self.mode == "lobby" then
				break
			end
			task.wait(0.1)
		end
		task.wait(0.3)
		self:_call("storyStart", chapter, stage, diff)
	end)
end

-- ストーリーの けっか（しあいが おわった その場で 出す）
function UI:storyResult(r: any, info: any?)
	local c = StoryConfig.get(r.chapter)
	local st = c and c.Stages[r.stage]
	local won = r.won == true
	local chips = {}
	if won then
		if (r.diamonds or 0) > 0 then
			table.insert(chips, { img = Art.Dia.one, n = r.diamonds })
		end
		if r.pass then
			table.insert(chips, { img = Art.UI.ic.ps_icon, n = r.pass })
		end
		if r.unlock then
			local jc = JobConfig.get(r.unlock)
			table.insert(chips, { img = Art.Type[r.unlock], text = Lang.f("%sが仲間になった！", jc and jc.Name or r.unlock), w = 170 })
		end
	end
	local prof = self.ctx.state.profile or {}
	local note = nil
	if not won then
		note = "おしい！ もう一度挑戦しよう"
	elseif c and c.Season and r.stage == #c.Stages and not (prof.Skins or {})[c.Skin] then
		note = "月影の忍はシーズンパスで手に入る！"
	elseif c and r.stage == #c.Stages and Mutation.hasEvo(r.chapter) and not (prof.OwnedEvo or {})[r.chapter] then
		note = "進化アバターはショップで手に入る！"
	elseif #chips == 0 then
		note = "クリア済みのステージ"
	elseif (r.stars or 3) < 3 then
		note = "落ちずにクリアで星3つ！"
	end
	local t = math.floor(r.time or 0)
	local mine: any = nil
	for _, row in info and info.rows or {} do
		if row.id == info.myId then
			mine = row
		end
	end
	local stars = won and (r.stars or 1) or 0
	self.storyResData = r
	self.res:show({
		title = won and "STAGE CLEAR!" or "TRY AGAIN",
		win = won,
		crown = won and st ~= nil and r.stage == #c.Stages,
		stars = stars,
		grade = won and ({ "B", "A", "S" })[stars] or nil,
		sub = st and Lang.f("%s  ステージ %s「%s」", c and c.Title or "", tostring(r.stage), st.Title) or "",
		stats = { { "KO", r.kos or 0 }, { "落ちた回数", r.falls or 0 }, { "最大コンボ", r.combo or 0 }, { "タイム", ("%d:%02d"):format(t // 60, t % 60) } },
		chips = chips,
		note = note,
		hero = info and info.myId,
		sig = mine and mine.sig,
		out = not won,
		job = r.job or self.ctx.state.job,
		name = mine and mine.name or player.DisplayName,
		again = (not won or not r.first) and function()
			self:_storyAgain(r.chapter, r.stage)
		end or nil,
		ok = function()
			self:_storyNext()
		end,
	})
end

function UI:showUnlock(jobId: string)
	local jc = JobConfig.get(jobId)
	local U = self.unlockUi
	U.img.Image = Art.Char[jobId] or Art.Type[jobId] or ""
	U.name.Text = Lang.f("%sが仲間になった！", jc and jc.Name or jobId)
	U.desc.Text = jc and jc.Desc or ""
	U.root.Visible = true
	local base = U.scale:GetAttribute("Base") or 1
	U.scale.Scale = base * 0.3
	TweenService:Create(U.scale, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = base }):Play()
	self.ctx.fx:play("cheer", 1.2, 0.8)
	self.ctx.fx:play("charge", 1.4, 0.6)
end

----------------------------------------------------------------- 場面の きりかえ（ロード画面）
function UI:_buildTransition()
	local tg = new("ScreenGui", { Name = "HeroTrans", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 50, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	local bg = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(18, 8, 32), BorderSizePixel = 0 }, tg)
	local art = image(bg, Art.UI.loading, { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop })
	local wipe = image(bg, Art.UI.wipe, { Size = UDim2.fromScale(0.9, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-0.6, 0.5), ScaleType = Enum.ScaleType.Fit, ZIndex = 2 })
	local t = label(wipe, { Size = UDim2.fromScale(0.5, 0.3), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Text = "", Font = Style.JP, Rotation = -8, ZIndex = 3, TextStrokeTransparency = 1 })
	new("UIStroke", { Thickness = 4, Color = INK }, t)
	-- ストーリー：その編の キャラを 大きく
	local char = image(bg, "", { Size = UDim2.fromScale(0.62, 1.05), AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1.02, 1.03), ScaleType = Enum.ScaleType.Fit, ImageTransparency = 1, ZIndex = 1 })
	local chap = label(bg, { Size = UDim2.fromScale(0.42, 0.1), AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromScale(0.04, 0.08), Text = "", Font = Style.JP, TextXAlignment = Enum.TextXAlignment.Left, Rotation = -4, ZIndex = 3, TextTransparency = 1, TextStrokeTransparency = 1 })
	local chapStroke = new("UIStroke", { Thickness = 4, Color = INK, Transparency = 1 }, chap)
	self.trans = { gui = tg, bg = bg, art = art, wipe = wipe, text = t, char = char, chap = chap, chapStroke = chapStroke }
end

-- きりかえの ときに 一瞬 ロード画面を はさむ（テレポートを かくす）
function UI:transition(text: string?, hold: number?, chapter: string?)
	local T = self.trans
	if not T then
		return
	end
	local token = {}
	self.transToken = token
	-- すでに おおっている（transitionCover）なら フェードインせず そのまま 続ける
	local covered = T.gui.Enabled and self.transCover == (chapter or "") and T.bg.BackgroundTransparency < 0.05
	self.transCover = nil
	if covered then
		T.text.Text = text or ""
		self:_transitionOut(token, hold or 0.6)
		return
	end
	T.text.Text = text or ""
	-- ストーリーは その編の ロード画面（専用の 絵が なければ キャラの 絵を 大きく）
	local storyArt = chapter and Art.Story[chapter]
	local charArt = chapter and not storyArt and Art.Char[chapter]
	T.art.Image = storyArt or Art.UI.loading
	T.char.Image = charArt or ""
	T.char.ImageTransparency = 1
	local chc = chapter and StoryConfig.get(chapter)
	local cjc = chapter and JobConfig.get(StoryConfig.job(chapter))
	T.chap.Text = chc and chc.Title or ""
	T.chap.TextColor3 = cjc and cjc.Color or YELLOW
	T.chap.TextTransparency = 1
	T.chapStroke.Transparency = 1
	T.gui.Enabled = true
	T.bg.BackgroundTransparency = 1
	T.art.ImageTransparency = 1
	T.wipe.ImageTransparency = 0
	T.text.TextTransparency = 0
	T.wipe.Position = UDim2.fromScale(-0.6, 0.5)
	TweenService:Create(T.bg, TweenInfo.new(0.12), { BackgroundTransparency = 0 }):Play()
	TweenService:Create(T.art, TweenInfo.new(0.12), { ImageTransparency = charArt and 0.72 or 0.15 }):Play()
	if charArt then
		T.char.Position = UDim2.fromScale(1.12, 1.03)
		TweenService:Create(T.char, TweenInfo.new(0.3, Enum.EasingStyle.Back), { ImageTransparency = 0, Position = UDim2.fromScale(1.02, 1.03) }):Play()
	end
	if chapter then
		TweenService:Create(T.chap, TweenInfo.new(0.2), { TextTransparency = 0 }):Play()
		TweenService:Create(T.chapStroke, TweenInfo.new(0.2), { Transparency = 0 }):Play()
	end
	TweenService:Create(T.wipe, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	self.ctx.fx:play("swing", 0.8, 0.6)
	self:_transitionOut(token, 0.22 + (hold or 0.6))
end

-- ロード画面を 出したまま 待つ（試合の 合図が 来たら transition が ひきつぐ。来なければ 数秒で 消える）
function UI:transitionCover(text: string?, chapter: string?)
	self:transition(text, 6, chapter)
	self.transCover = chapter or ""
	-- 会話の 絵から すぐ 切りかえる（フェードの すきまに ロビーが 見えない ように）
	local T = self.trans
	if T then
		local now = TweenInfo.new(0)
		TweenService:Create(T.bg, now, { BackgroundTransparency = 0 }):Play()
		TweenService:Create(T.art, now, { ImageTransparency = 0.15 }):Play()
		TweenService:Create(T.wipe, now, { Position = UDim2.fromScale(0.5, 0.5) }):Play()
		if chapter then
			TweenService:Create(T.chap, now, { TextTransparency = 0 }):Play()
			TweenService:Create(T.chapStroke, now, { Transparency = 0 }):Play()
			T.chap.TextTransparency = 0
			T.chapStroke.Transparency = 0
		end
		-- 0びょうの トウィーンで 前の フェードを 止めてから、すぐ 値を 入れる
		T.bg.BackgroundTransparency = 0
		T.art.ImageTransparency = 0.15
		T.wipe.Position = UDim2.fromScale(0.5, 0.5)
	end
end

function UI:transitionEnd()
	if self.trans and self.trans.gui.Enabled then
		self.transCover = nil
		local token = {}
		self.transToken = token
		self:_transitionOut(token, 0)
	end
end

function UI:_transitionOut(token: any, delay: number)
	local T = self.trans
	task.delay(delay, function()
		if self.transToken ~= token then
			return
		end
		TweenService:Create(T.wipe, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(1.6, 0.5) }):Play()
		TweenService:Create(T.bg, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(T.art, TweenInfo.new(0.3), { ImageTransparency = 1 }):Play()
		TweenService:Create(T.char, TweenInfo.new(0.3), { ImageTransparency = 1 }):Play()
		TweenService:Create(T.chap, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
		TweenService:Create(T.chapStroke, TweenInfo.new(0.3), { Transparency = 1 }):Play()
		task.delay(0.32, function()
			if self.transToken == token then
				T.gui.Enabled = false
			end
		end)
	end)
end

----------------------------------------------------------------- 奥義の 演出（バナーなし）
function UI:_buildUltBanner()
	-- 時間停止中に 画面を 暗く
	self.ultDim = new("Frame", { Name = "UltDim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 1 }, self.fxGui)
	-- 画面の ふちが 光る（まんなかは 見える）
	local edge = new("Frame", { Name = "UltEdge", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 44 }, self.fxGui)
	local sides = {}
	local function side(size: UDim2, pos: UDim2, rot: number)
		local f = new("Frame", { Size = size, Position = pos, BackgroundColor3 = YELLOW, BorderSizePixel = 0, ZIndex = 44 }, edge)
		new("UIGradient", { Rotation = rot, Transparency = NumberSequence.new(0.15, 1) }, f)
		table.insert(sides, f)
	end
	side(UDim2.new(1, 0, 0, 70), UDim2.fromScale(0, 0), 90)
	side(UDim2.new(1, 0, 0, 70), UDim2.new(0, 0, 1, -70), -90)
	side(UDim2.new(0, 70, 1, 0), UDim2.fromScale(0, 0), 0)
	side(UDim2.new(0, 70, 1, 0), UDim2.new(1, -70, 0, 0), 180)
	self.ultEdge = edge
	self.ultSides = sides
end

local function jobColor(job: string): Color3
	local jc = JobConfig.get(job)
	return jc and jc.Color or YELLOW
end

-- 時間停止：画面が 暗くなり、ふちが 光る
function UI:ultFreeze(job: string, dur: number)
	local col = jobColor(job)
	local token = {}
	self.ultToken = token
	local d = self.ultDim
	d.Visible = true
	d.BackgroundTransparency = 1
	TweenService:Create(d, TweenInfo.new(0.12), { BackgroundTransparency = 0.5 }):Play()
	self.ultEdge.Visible = false
	local _ = col
	task.delay(dur, function()
		if self.ultToken == token then
			TweenService:Create(d, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
		end
	end)
end

-- はなった しゅんかん：白く 光って ふちが きえていく
function UI:ultRelease(job: string)
	local col = jobColor(job)
	local token = {}
	self.ultToken = token
	TweenService:Create(self.ultDim, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
	-- ふちが 一瞬だけ 光る（まんなかは 色を のせない）
	self.ultEdge.Visible = true
	for _, f in self.ultSides do
		f.BackgroundColor3 = col:Lerp(Color3.new(1, 1, 1), 0.5)
		f.BackgroundTransparency = 0.3
		TweenService:Create(f, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
	end
	self.flash.BackgroundTransparency = 0.88
	TweenService:Create(self.flash, TweenInfo.new(0.12), { BackgroundTransparency = 1 }):Play()
	task.delay(0.75, function()
		if self.ultToken == token then
			self.ultEdge.Visible = false
			self.ultDim.Visible = false
		end
	end)
end

----------------------------------------------------------------- しあい中の %カード
function UI:_buildHud()
	local hud = new("Frame", { Size = UDim2.new(1, -20, 0, 158), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), BackgroundTransparency = 1 }, self.gui)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder }, hud)
	self.hud = hud
	-- PC：右下に 奥義アイコン（まわりが ゲージ）
	if not UserInputService.TouchEnabled then
		local box = new("Frame", { Name = "UltBox", Size = UDim2.fromOffset(120, 120), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), BackgroundTransparency = 1, Visible = false, ZIndex = 3 }, self.gui)
		autoScale(box, 700, 0.6, 1)
		self:_ultRing(box, UDim2.fromScale(0.5, 0.5), 116)
		local ic = image(box, Art.Icon.burst, { Size = UDim2.fromOffset(84, 84), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 5 })
		local key = new("Frame", { Size = UDim2.fromOffset(32, 32), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -10, 1, -10), BackgroundColor3 = INK, ZIndex = 6 }, box)
		corner(key, 8)
		stroke(key, 2, YELLOW)
		label(key, { Size = UDim2.fromScale(1, 1), Text = "L", Font = EN, ZIndex = 7 })
		self.ultBtn = ic
		self.ultMeter = box
	end
	self.hudScale = new("UIScale", {}, hud)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		self:_fitHud()
	end)
	self:_fitHud()
end

-- %カードの ならびを、右下の ボタン（スマホ）や 奥義・エモート（PC）に かからない 場所に おさめる
function UI:_fitHud()
	local hud, sc = self.hud, self.hudScale
	if not hud or not sc then
		return
	end
	local vp = workspace.CurrentCamera.ViewportSize
	local base = math.clamp(math.min(vp.Y / (TOUCH and 880 or 860), vp.X / 1000), 0.42, 1) -- スマホでは 画面の たての 2わり いない（たたかいを かくさない）
	if vp.X < 300 then
		-- 画面の 大きさが まだ わからない
		sc.Scale = base
		hud.AnchorPoint = Vector2.new(0.5, 1)
		hud.Size = UDim2.new(1, -20, 0, 158)
		hud.Position = UDim2.new(0.5, 0, 1, -6)
		return
	end
	-- 右の じゃまもの（いちばん 左の はし）
	local right = vp.X - 8
	for _, g in { self.touchHolder, self.emoteBtn, self.ultMeter } do
		if g and g:IsA("GuiObject") and g.AbsoluteSize.X > 0 then
			right = math.min(right, g.AbsolutePosition.X - 10)
		end
	end
	-- 左：スマホは スティックの ぶん あける
	local left = TOUCH and vp.X * 0.2 or 10
	local n = 0
	for _ in self.cards do
		n += 1
	end
	n = math.max(n, 1)
	local need = n * 176 + (n - 1) * 10
	local avail = math.max(120, right - left)
	local k = math.min(base, avail / need)
	sc.Scale = k
	hud.AnchorPoint = Vector2.new(0.5, 1)
	hud.Size = UDim2.new(0, avail / k, 0, 158)
	hud.Position = UDim2.new(0, (left + right) / 2, 1, -6)
end

function UI:_card(f: any)
	local c = self.cards[f.id]
	if c then
		return c
	end
	-- 入った じゅんに 色（赤・青・黄・緑）
	self.slotN = (self.slotN or 0) + 1
	local slot = (self.slotN - 1) % 4 + 1
	if TEAM_COLOR[f.team] then
		slot = f.team == "red" and 1 or 2
	end
	local fr = new("Frame", { Size = UDim2.fromOffset(176, 156), BackgroundTransparency = 1 }, self.hud)
	local art = image(fr, Art.UI.card[slot], { Size = UDim2.fromOffset(176, 113), Position = UDim2.fromOffset(0, 32), ScaleType = Enum.ScaleType.Stretch })
	-- じぶんの カード：うしろが 黄色く ひかる
	local mine = new("Frame", { Name = "Mine", Size = UDim2.new(1, 4, 1, -30), Position = UDim2.fromOffset(-2, 30), BackgroundColor3 = YELLOW, BackgroundTransparency = 0.72, Visible = false, ZIndex = 0 }, fr)
	corner(mine, 12)
	stroke(mine, 4, YELLOW)
	local icon = image(art, faceOf(f.face, f.job), { Size = UDim2.fromScale(0.3, 0.47), Position = UDim2.fromScale(0.115, 0.27) })
	local face = Portrait.new(art, { Size = UDim2.fromOffset(62, 62), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.245, 0.515), ZIndex = 2 })
	local pct = label(art, { Size = UDim2.fromScale(0.46, 0.42), Position = UDim2.fromScale(0.46, 0.17), Text = "0%", Font = EN, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 1 })
	new("UIStroke", { Thickness = 3, Color = INK }, pct)
	local name = label(art, { Size = UDim2.fromScale(0.53, 0.23), Position = UDim2.fromScale(0.39, 0.57), Text = f.name, Font = JP2, TextXAlignment = Enum.TextXAlignment.Right })
	if f.bot then
		-- NPC の しるし（名前に かさねない）
		image(art, Art.Icon.bot, { Size = UDim2.fromScale(0.16, 0.25), Position = UDim2.fromScale(0.3, 0.12), ZIndex = 3 })
	end
	-- のこり ストック：カードの 上に 大きな まるい コマで ならべる（へった ぶんは 黒い 穴に なる）
	local sbar = new("Frame", { Size = UDim2.fromOffset(168, 38), Position = UDim2.fromOffset(4, 0), BackgroundColor3 = INK, BackgroundTransparency = 0.15, ZIndex = 4 }, fr)
	corner(sbar, 19)
	local sline = stroke(sbar, 3, Color3.new(1, 1, 1))
	local pips = {}
	for i = 1, 5 do
		local b = new("Frame", { Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = rgb(45, 38, 62), Visible = false, ZIndex = 5 }, sbar)
		corner(b, 14)
		local bs = stroke(b, 2, INK)
		local im = image(b, "", { Size = UDim2.fromScale(0.94, 0.94), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 6 })
		pips[i] = { root = b, stroke = bs, icon = im }
	end
	local snum = label(sbar, { Size = UDim2.fromOffset(84, 32), Position = UDim2.fromOffset(72, 3), Text = "", Font = EN, TextXAlignment = Enum.TextXAlignment.Left, Visible = false, ZIndex = 6 })
	-- 奥義ゲージ（カードの 下）
	local mback = new("Frame", { Size = UDim2.new(1, -14, 0, 18), Position = UDim2.new(0, 7, 1, -15), BorderSizePixel = 0 }, fr)
	local mfill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = YELLOW, BorderSizePixel = 0 }, mback)
	Style.gauge(mback, 18, { mfill })
	local you = label(fr, { Size = UDim2.fromOffset(64, 28), Position = UDim2.fromOffset(-2, 32), Text = "YOU", Font = EN, TextColor3 = YELLOW, Visible = false, Rotation = -8, ZIndex = 8 })
	new("UIStroke", { Thickness = 3, Color = INK }, you)
	c = { frame = fr, art = art, icon = icon, portrait = face, pct = pct, name = name, pips = pips, sbar = sbar, sline = sline, snum = snum, maxStock = 0, lastStock = -1, mfill = mfill, you = you, mine = mine, slot = slot, last = -1, team = TEAM_COLOR[f.team] }
	self.cards[f.id] = c
	return c
end

-- ストックの コマを かきなおす
function UI:_stocks(c: any, n: number, job: string, col: Color3, mine: boolean)
	if c.lastStock == n and c.stockJob == job then
		return
	end
	local lost = c.lastStock > n
	c.lastStock, c.stockJob = n, job
	c.maxStock = math.max(c.maxStock, n)
	local many = c.maxStock > 5 -- 多い ときは コマ 1つ と「×8」
	local total = many and 1 or math.max(c.maxStock, 1)
	local gap = total >= 5 and 31 or 34
	for i, p in c.pips do
		p.root.Visible = i <= total
		if i <= total then
			local on = many and n > 0 or i <= n
			p.root.Position = many and UDim2.fromOffset(48, 19) or UDim2.fromOffset(84 + (i - (total + 1) / 2) * gap, 19)
			p.root.BackgroundColor3 = on and col or rgb(38, 32, 52)
			p.stroke.Color = on and Color3.new(1, 1, 1) or rgb(80, 72, 100)
			p.icon.Image = Art.Type[job] or ""
			p.icon.ImageColor3 = on and Color3.new(1, 1, 1) or rgb(30, 25, 42)
			p.icon.ImageTransparency = on and 0 or 0.45
			if lost and i == n + 1 then
				-- いま へった コマ：大きく 赤く はじける
				p.root.Size = UDim2.fromOffset(46, 46)
				p.root.BackgroundColor3 = RED
				TweenService:Create(p.root, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(28, 28), BackgroundColor3 = rgb(38, 32, 52) }):Play()
			end
		end
	end
	c.snum.Visible = many
	c.snum.Text = "×" .. n
	-- さいごの 1つ：赤い ふちで しらせる
	c.sline.Color = c.team or n == 1 and rgb(255, 70, 80) or (mine and YELLOW or Color3.new(1, 1, 1))
	if lost then
		c.sbar.BackgroundColor3 = RED
		TweenService:Create(c.sbar, TweenInfo.new(0.5), { BackgroundColor3 = INK }):Play()
	end
end

-- 2対2：頭の 上に チームの 色の しるし（味方は「味方」）
function UI:_teamMark(f: any)
	local col = TEAM_COLOR[f.team]
	local cam = self.ctx.cam
	if not col or f.id == player.UserId or typeof(cam) ~= "table" then
		return
	end
	local char = cam:modelOf(f.id)
	local head = char and char:FindFirstChild("Head")
	if not head or head:FindFirstChild("HA_Team") then
		return
	end
	local bb = new("BillboardGui", { Name = "HA_Team", Size = UDim2.fromOffset(90, 44), StudsOffsetWorldSpace = Vector3.new(0, Gear.headY(head.Parent) + 3.2, 0), AlwaysOnTop = true, Adornee = head.Parent:FindFirstChild("HumanoidRootPart") or head }, head)
	local ally = f.team == self.fightTeam
	local t = label(bb, { Size = UDim2.fromScale(1, 1), Text = ally and Lang.t("味方") .. "\n▼" or "▼", TextColor3 = col:Lerp(Color3.new(1, 1, 1), 0.25), TextStrokeTransparency = 1 })
	new("UIStroke", { Thickness = 3, Color = INK }, t)
	self.teamMarks = self.teamMarks or {}
	table.insert(self.teamMarks, bb)
end

function UI:setFighters(list: { any })
	local seen = {}
	local myId = player.UserId
	local myMeter = 0
	local myPower = nil
	local bossRow = nil
	local others = 0
	for i, f in list do
		if f.id == myId then
			myMeter = f.meter or 0
			myPower = f.power
			self.fightTeam = f.team
		end
		if f.maxHp then
			bossRow = f
		elseif self.practice.on and ((f.owner and f.owner ~= myId) or (not f.owner and f.id ~= myId and others >= 3)) then
			-- 練習部屋：ほかの 人の 人形は 出さない、人は 3人まで
			continue
		elseif self.mode == "match" then
			seen[f.id] = true
			if f.id ~= myId and not f.owner then
				others += 1
			end
			local c = self:_card(f)
			local jc = JobConfig.get(f.job)
			c.frame.LayoutOrder = f.id == myId and 0 or i + (f.team == "blue" and 10 or 0)
			self:_teamMark(f)
			c.you.Visible = f.id == myId
			c.mine.Visible = f.id == myId
			c.icon.Image = faceOf(f.face, f.job)
			c.icon.Visible = not c.portrait:update(f.id)
			c.portrait.root.GroupColor3 = (f.out or f.dead) and rgb(110, 100, 130) or Color3.new(1, 1, 1)
			c.name.Text = f.name
			local p = math.floor(f.pct)
			c.pct.Text = (f.out and "OUT") or (f.dead and "—") or (p .. "%")
			-- ％の 数字の きせかえ（その人の えらんだ もの）
			if f.out or f.dead then
				Style.number(c.pct, "classic", 0)
				c.pct.TextColor3 = rgb(150, 150, 160)
			else
				Style.number(c.pct, f.num, p)
			end
			-- うごく きせかえは まいフレーム かきなおす（_animNumbers）
			c.num = (not f.out and not f.dead) and f.num or nil
			c.numPct = p
			if p > c.last and c.last >= 0 and not f.dead then
				c.pct.Rotation = math.random(-8, 8)
				c.pct.Size = UDim2.fromScale(0.52, 0.5)
				TweenService:Create(c.pct, TweenInfo.new(0.2), { Rotation = 0, Size = UDim2.fromScale(0.46, 0.42) }):Play()
			end
			c.last = p
			c.sbar.Visible = not self.practice.on and f.stocks ~= nil -- ストックの ない 遊び（スライム・ラッシュ）では 出さない
			self:_stocks(c, math.max(0, f.stocks or 0), f.job, jc and jc.Color or Color3.new(1, 1, 1), f.id == myId)
			local m = math.clamp((f.meter or 0) / 100, 0, 1)
			c.mfill.Size = UDim2.fromScale(m, 1)
			c.mfill.BackgroundColor3 = m >= 1 and Color3.fromHSV((os.clock() * 0.8) % 1, 0.6, 1) or YELLOW
			c.art.ImageTransparency = f.out and 0.5 or 0
		end
	end
	for id, c in self.cards do
		if not seen[id] then
			c.frame:Destroy()
			self.cards[id] = nil
		end
	end
	if next(self.cards) == nil then
		self.slotN = 0
	end
	local nCards = 0
	for _ in self.cards do
		nCards += 1
	end
	if nCards ~= self.hudN then
		self.hudN = nCards
		self:_fitHud()
	end
	self.raid:setBoss(self.mode == "match" and bossRow or nil)
	self:setMeter(myMeter)
	self:setPower(myPower)
end

-- 奥義の あとの へんしん：のこり 時間（上の まん中）
function UI:setPower(left: number?)
	self.powerEnds = left and left > 0 and os.clock() + left or nil
	self:_tickPower()
end

function UI:_buildPower()
	local fr = new("Frame", { Name = "Power", Size = UDim2.fromOffset(232, 38), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 64), BackgroundColor3 = Style.PANEL, BackgroundTransparency = 0.12, Visible = false, ZIndex = 15 }, self.gui)
	corner(fr, 8)
	stroke(fr, 1.5, YELLOW)
	autoScale(fr, 720, 0.6, 1)
	image(fr, Art.UI.ic.power, { Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(3, 0), ZIndex = 16 })
	local t = label(fr, { Size = UDim2.new(1, -84, 0, 20), Position = UDim2.fromOffset(38, 7), Text = "変身中！ 攻撃力2倍", Font = JP2, TextStrokeTransparency = 0.6, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 16 })
	Style.cap(t, 16)
	local n = label(fr, { Size = UDim2.fromOffset(36, 24), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 5), Text = "", Font = EN, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 16 })
	local back = new("Frame", { Size = UDim2.new(1, -16, 0, 3), Position = UDim2.new(0, 8, 1, -6), BackgroundColor3 = INK, BorderSizePixel = 0, ZIndex = 16 }, fr)
	local bar = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = YELLOW, BorderSizePixel = 0, ZIndex = 17 }, back)
	self.powerUi = { fr = fr, n = n, bar = bar }
end

function UI:_tickPower()
	local left = self.powerEnds and self.powerEnds - os.clock() or 0
	local p = self.powerUi
	if left <= 0 then
		self.powerEnds = nil
		if p then
			p.fr.Visible = false
		end
		return
	end
	-- 上の まん中の ほかの 表示（コイン・ボスの 体力）の 下に
	local y = 64
	local farm, raid = self.farm, self.raid
	if farm and farm.counter.Visible then
		y = 66 + 48 * farm.counterScale.Scale + 10
	elseif raid and raid.bar.Visible then
		y = 66 + 64 * raid.barScale.Scale + 10
	end
	p.fr.Position = UDim2.new(0.5, 0, 0, y)
	local rep = self.ctx.replay
	p.fr.Visible = not self.results.Visible and not (type(rep) == "table" and rep.playing)
	p.n.Text = tostring(math.min(JobConfig.Ult.PowerTime, math.ceil(left)))
	p.bar.Size = UDim2.fromScale(math.clamp(left / JobConfig.Ult.PowerTime, 0, 1), 1)
end

----------------------------------------------------------------- タッチの ボタン
function UI:_buildTouch()
	if not UserInputService.TouchEnabled then
		return
	end
	local tg = new("ScreenGui", { Name = "HeroTouch", ResetOnSpawn = false, DisplayOrder = 5, IgnoreGuiInset = true }, player:WaitForChild("PlayerGui"))
	local holder = new("Frame", { Size = UDim2.fromOffset(300, 250), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -8), BackgroundTransparency = 1 }, tg)
	self.touchHolder = holder
	autoScale(holder, 600, 0.65, 1.1)
	local function round(img: string, pos: UDim2, size: number, kind: string): ImageButton
		local b = new("ImageButton", { Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Fit, Active = true }, holder)
		local last = 0
		local function fire()
			local now = os.clock()
			if now - last < 0.08 then
				return
			end
			last = now
			b.Size = UDim2.fromOffset(size * 0.88, size * 0.88)
			task.delay(0.1, function()
				b.Size = UDim2.fromOffset(size, size)
			end)
			if kind == "jump" then
				self.ctx.fighter:touchJump()
			else
				self.ctx.fighter:press(kind)
			end
		end
		b.MouseButton1Down:Connect(fire)
		b.InputBegan:Connect(function(io)
			if io.UserInputType == Enum.UserInputType.Touch then
				fire()
			end
		end)
		-- はなした（タメ攻撃）
		local function up()
			if kind ~= "jump" then
				self.ctx.fighter:releasePress(kind)
			end
		end
		b.MouseButton1Up:Connect(up)
		b.InputEnded:Connect(function(io)
			if io.UserInputType == Enum.UserInputType.Touch then
				up()
			end
		end)
		b.MouseLeave:Connect(up)
		return b
	end
	-- ならび：右下 ジャンプ、その左 こうげき、上に わざ・奥義（かさならない）
	round(Art.Icon.jump, UDim2.fromOffset(246, 196), 100, "jump")
	round(Art.Icon.attack, UDim2.fromOffset(128, 188), 112, "attack")
	round(Art.Icon.special, UDim2.fromOffset(210, 80), 90, "special")
	local ult = round(Art.Icon.burst, UDim2.fromOffset(84, 74), 82, "ult")
	-- Roblox の ジャンプボタンは かくす（じぶんの ボタンと かさなるので）
	task.spawn(function()
		while tg.Parent do
			local tgui = player.PlayerGui:FindFirstChild("TouchGui")
			local jb = tgui and tgui:FindFirstChild("JumpButton", true)
			if jb and jb:IsA("GuiObject") and jb.Visible then
				jb.Visible = false
			end
			task.wait(0.5)
		end
	end)
	ult.ImageTransparency = 0.6
	ult.ZIndex = 5
	self:_ultRing(holder, UDim2.fromOffset(84, 74), 112)
	self.ultBtn = ult
	self.touch = tg
end

-- 奥義ボタンを ぐるっと かこむ ゲージ（つぶを ならべた わ）
local RING_N = 30
function UI:_ultRing(parent: Instance, pos: UDim2, d: number)
	local box = new("Frame", { Name = "UltRing", Size = UDim2.fromOffset(d, d), AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, BackgroundTransparency = 1, ZIndex = 2 }, parent)
	local track = new("Frame", { Size = UDim2.new(1, -4, 1, -4), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = rgb(20, 10, 35), BackgroundTransparency = 0.35, ZIndex = 2 }, box)
	corner(track, d)
	stroke(track, 3)
	local r = d / 2 - 9
	local segs = {}
	for i = 1, RING_N do
		local a = (i - 0.5) / RING_N * math.pi * 2
		local sg = new("Frame", {
			Size = UDim2.fromOffset(math.max(5, d * 0.06), math.max(10, d * 0.13)),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.sin(a) * r, 0.5, -math.cos(a) * r),
			Rotation = math.deg(a),
			BackgroundColor3 = rgb(70, 60, 90),
			BorderSizePixel = 0,
			ZIndex = 3,
		}, box)
		corner(sg, 3)
		table.insert(segs, sg)
	end
	self.ultRings = self.ultRings or {}
	table.insert(self.ultRings, { box = box, segs = segs })
end

function UI:setMeter(m: number)
	local full = m >= 100
	local lit = math.floor(math.clamp(m / 100, 0, 1) * RING_N + 1e-6)
	local t = os.clock()
	for _, R in self.ultRings or {} do
		for i, sg in R.segs do
			if full then
				sg.BackgroundColor3 = Color3.fromHSV((t * 0.9 + i / RING_N) % 1, 0.55, 1)
				sg.BackgroundTransparency = 0
			elseif i <= lit then
				sg.BackgroundColor3 = rgb(255, 205, 40):Lerp(rgb(120, 255, 90), i / RING_N)
				sg.BackgroundTransparency = 0
			else
				sg.BackgroundColor3 = rgb(70, 60, 90)
				sg.BackgroundTransparency = 0.3
			end
		end
		R.box.Rotation = full and (t * 90) % 360 or 0
	end
	if self.ultBtn then
		self.ultBtn.ImageTransparency = full and 0 or 0.65
		self.ultBtn.Rotation = full and math.sin(os.clock() * 6) * 8 or 0
	end
	if full and not self.meterWasFull and self.mode == "match" and not (self.tutorial and self.tutorial.on) then
		self:notice(TOUCH and "奥義ボタンが使える！" or "奥義OK！ Lキーで放て！", Art.UI.ic.star)
		self.ctx.fx:play("charge", 1.4, 0.5)
	end
	self.meterWasFull = full
end

----------------------------------------------------------------- 結果
function UI:_buildResults()
	self.res = ResultUI.new(self)
	self.results, self.resTitle = self.res.root, self.res.title
end

-- OK：おした 人から ロビーへ
function UI:_showRes(o: any)
	o.okText = "OK"
	o.ok = function()
		self:_call("resultsOk")
	end
	self.res:show(o)
end

-- 人の ならび（したに いる ほど 下の じゅん）
function UI:_resRows(info: any, text: (any) -> string): ({ any }, any)
	local list, mine = {}, nil
	for _, row in info.rows or {} do
		local me = row.id == info.myId
		if me then
			mine = row
		end
		table.insert(list, { rank = row.rank, mine = me, team = row.team, face = faceOf(row.face, row.job), name = row.name, bot = row.bot, info = text(row), coins = not row.bot and (row.coins or 0) or nil })
	end
	return list, mine
end

function UI:showResults(info: any)
	if info.quit then
		self:_quitResults(info)
		return
	end
	if typeof(info.raid) == "table" then
		self:_raidResults(info)
		return
	end
	if typeof(info.farm) == "table" then
		self.farm:showResults(info)
		return
	end
	local list, me = self:_resRows(info, function(row)
		return Lang.f("KO %d ／ 落ち %d", row.kos, row.falls)
	end)
	local rank, last, first = me and me.rank or 0, 0, nil
	for _, row in info.rows or {} do
		last = math.max(last, row.rank)
		first = first or row.rank == 1 and row or nil
	end
	-- さいごの 順位は 負け。あいだは 銀・銅の つばさ
	local win = rank == 1 or rank > 1 and rank < last
	local chips = {}
	if me then
		table.insert(chips, { img = Art.UI.ic.star2, n = me.combo or 0, pre = "", post = " COMBO", w = 132, col = Color3.new(1, 1, 1) })
		if me.bp then
			table.insert(chips, { img = Art.Icon.trophy, n = me.bp, post = " BP", w = 118, col = me.bp >= 0 and rgb(130, 240, 150) or rgb(255, 130, 130) })
		end
		if (me.coins or 0) > 0 then
			table.insert(chips, { img = Art.Icon.coin, n = me.coins, post = me.mul and " (×2)" or nil, w = me.mul and 144 or nil })
		end
	end
	self:_showRes({
		title = rank == 1 and "YOU WIN!" or info.winTeam and "YOU LOSE" or rank > 1 and (rank .. (rank == 2 and "nd" or rank == 3 and "rd" or "th") .. " PLACE") or "RESULTS",
		win = win,
		tier = math.clamp(rank, 1, 3),
		crown = rank == 1,
		stars = win and 4 - rank or 0,
		sub = Lang.f("%s ・ %s", info.stageName or "", info.why == "time" and "タイムアップ" or info.why == "giant" and "巨大ミュータント撃破" or "決着"),
		players = list,
		chips = chips,
		note = me and me.friend and "友だち +25%" or nil,
		-- うつるのは いつも 1位の 人
		hero = first and first.id,
		job = first and first.job,
		name = first and first.name,
		tag = "WINNER",
		champ = true,
		sig = first and first.sig,
		loser = me and rank == last and info.myId or nil,
		loserJob = me and me.job,
	})
end

-- レイドの けっか：勝ち負け、メダル、ひょうか（S・A・B）、ダメージじゅん
function UI:_raidResults(info: any)
	local rd = info.raid
	local cfg = RaidConfig.get(rd.boss)
	local me = rd.me or {}
	local won = rd.won == true
	local list, row = self:_resRows(info, function(q)
		return Lang.f("ダメージ %d", q.dmg or 0)
	end)
	local bits = {}
	if me.none then
		table.insert(bits, "今日の報酬は受け取り済み")
	end
	if me.first then
		table.insert(bits, "今日の初クリア！")
	end
	if me.week then
		table.insert(bits, "週のチャレンジ達成！")
	end
	if not won then
		table.insert(bits, Lang.f("ボスのHPを%d%%けずった", math.floor(100 * (1 - (rd.hp or 0) / math.max(1, rd.maxHp or 1)))))
	end
	for i, t in bits do
		bits[i] = Lang.t(t)
	end
	local chips = {}
	if (me.medals or 0) > 0 then
		table.insert(chips, { img = Art.UI.ic.medal, n = me.medals })
	end
	if row and (row.coins or 0) > 0 then
		table.insert(chips, { img = Art.Icon.coin, n = row.coins, post = me.mul and " (×2)" or nil, w = me.mul and 144 or nil })
	end
	self:_showRes({
		title = won and "RAID CLEAR!" or "RAID FAILED",
		win = won,
		crown = me.rank == "S",
		stars = won and (me.rank == "S" and 3 or me.rank == "A" and 2 or 1) or 0,
		grade = me.rank,
		sub = Lang.name(cfg and cfg.Name or ""),
		players = list,
		chips = chips,
		note = table.concat(bits, " ・ "),
		hero = info.myId,
		job = row and row.job or self.ctx.state.job,
		name = row and row.name,
	})
end

----------------------------------------------------------------- きりかえ
function UI:_syncHud()
	local open = false
	for _, w in { self.typeWin, self.roomsWin, self.createWin, self.inviteWin, self.kindWin, self.shopWin, self.setWin, self.pet and self.pet.win, self.tutWin, self.storyWin, self.raidWin, self.farmWin, self.diaWin, self.dailyWin, self.event and self.event.win, self.guide and self.guide.win, self.mastery and self.mastery.win, self.pass and self.pass.win, self.rankWin, self.week.win, self.admin.win, self.talk and self.talk.root, self.unlockUi and self.unlockUi.root } do
		if w and w.Visible then
			open = true
		end
	end
	if self.gacha and self.gacha:isOpen() then
		open = true
	end
	local lobby = self.mode == "lobby"
	local res = self.results.Visible -- けっか画面の うしろには なにも 出さない
	-- まどの あいだは「ロビーへ・やめる」も しまう（コイン・ダイヤ・×に かさなる）
	if self.quitBtn then
		self.quitBtn.Visible = self.quitOn == true and self.mode == "match" and not open and not res
	end
	self.menu.Visible = lobby and not open and not res
	-- まどの うしろは 暗くして、せつめい・スタンプは しまう
	if self.scrim then
		self.scrim.Visible = open
	end
	if self.help then
		self.help.Visible = lobby and not open and not res
	end
	if self.emoteBtn then
		self.emoteBtn.Visible = not open and not self.results.Visible
	end
	self.coinFrame.Visible = (lobby or open) and not res
	self:_placeMoney(open)
	if not lobby and self.phone and self.phone.Visible then
		self.setMenuOpen(false)
	end
	if self.ultMeter then
		self.ultMeter.Visible = not lobby and not self.results.Visible
	end
	if self.quickBtn then
		-- 大きい ボタンは はじめての 人と さがし中だけ（ふだんは スマホの 中）
		self.quickBtn.Visible = lobby and not res and not open and (self.newbie == true or self.quickIn == true)
	end
	if self.questRoot then
		self.questRoot.Visible = lobby and not open and not res
	end
	if self.guide then
		self.guide:sync(lobby and not open and not res)
	end
end

-- 練習部屋：時間も ストックも なし。出る ボタンは「ロビーへ」
function UI:setPractice(on: boolean)
	self.practice:show(on)
	self.quitText.Text = on and "ロビーへ" or "試合をやめる"
	if on then
		self.matchKind = "practice"
		self.timer.Visible = false
		self:setQuit(true)
		if self.tutorial and self.tutorial.pending then
			self.tutorial:start()
		end
	elseif self.tutorial then
		self.tutorial:stop()
	end
end

function UI:setMode(mode: string)
	self.mode = mode
	player:SetAttribute("HA_PetLane", mode ~= "lobby") -- ペットの いる 場所（対戦中は キャラの おくがわ）
	if self.practice then
		self:setPractice(false)
	end
	local lobby = mode == "lobby"
	if mode == "lobby" then
		self.res:hide()
	end
	for _, bb in self.teamMarks or {} do
		bb:Destroy()
	end
	self.teamMarks = nil
	self:_syncHud()
	if self.emotePanel then
		self.emotePanel.Visible = false
	end
	self.timer.Visible = not lobby
	if self.ultMeter then
		self.ultMeter.Visible = not lobby
	end
	if not lobby then
		self:closeAll()
		self.title.Visible = false
		self.gatePrompt.Visible = false
	end
	for id, c in self.cards do
		c.frame:Destroy()
		self.cards[id] = nil
	end
	if self.raid then
		self.raid:setBoss(nil)
	end
	if self.farm and lobby then
		self.farm:endMatch()
	end
	if lobby or mode == "match" then
		self:setSpectate(false)
	end
	if lobby then
		self:setQuit(false)
	end
	-- KO の おしらせ：ロビーでは スマホアイコン（右上）の 下に
	if self.feed then
		self.feed.Position = UDim2.new(1, -12, 0, lobby and self.top + 172 or self.top)
	end
	self:setMyRoom(self.myRoom)
end

----------------------------------------------------------------- 退会（しあい中 右上）
-- ロビーでは スマホアイコンが ある 右上の 角。Roblox の メニュー（左上）・キャプチャ（右の まん中）と かさならない
function UI:_buildQuit()
	local b = new("TextButton", { Name = "QuitBtn", Size = UDim2.fromOffset(136, 44), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, self.top - 10), BackgroundColor3 = rgb(90, 40, 60), BackgroundTransparency = 0.1, Text = "", AutoButtonColor = true, Visible = false, ZIndex = 20 }, self.gui)
	corner(b, 22)
	stroke(b, 3, rgb(255, 150, 170))
	autoScale(b, 720, 0.7, 1)
	image(b, Art.UI.ic.door, { Size = UDim2.fromOffset(30, 30), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), ZIndex = 21 })
	self.quitText = label(b, { Size = UDim2.new(1, -46, 1, -8), Position = UDim2.fromOffset(40, 4), Text = "試合をやめる", ZIndex = 21 })
	b.Activated:Connect(function()
		self.ctx.fx:play("click")
		if self.practice.on then
			self:_call("practice", false)
			return
		end
		self:_askQuit(true)
	end)
	self.quitBtn = b

	-- たしかめる まど（まん中）
	local dim = new("TextButton", { Name = "QuitAsk", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 60 }, self.gui)
	Style.bleed(dim)
	local box = new("Frame", { Size = UDim2.fromOffset(440, 230), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Style.PANEL, ZIndex = 61 }, dim)
	corner(box, 18)
	stroke(box, 5)
	autoScale(box, 520, 0.6, 1.1)
	local head = new("Frame", { Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = rgb(170, 50, 80), ZIndex = 62 }, box)
	corner(head, 18)
	local ht = label(head, { Size = UDim2.new(1, -20, 1, -10), Position = UDim2.fromOffset(10, 5), Text = "試合をやめる？", ZIndex = 63 })
	Style.icon(ht, Art.UI.ic.door)
	self.quitAskText = label(box, { Size = UDim2.new(1, -32, 0, 80), Position = UDim2.fromOffset(16, 62), Text = "", Font = JP2, TextWrapped = true, ZIndex = 62 })
	local yes = button(box, "試合をやめる", rgb(200, 60, 90), { Size = UDim2.new(0.5, -22, 0, 56), Position = UDim2.new(0, 16, 1, -70), ZIndex = 62 })
	local no = button(box, "つづける", GREEN, { Size = UDim2.new(0.5, -22, 0, 56), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 1, -70), ZIndex = 62 })
	yes.Activated:Connect(function()
		self.ctx.fx:play("click")
		self:_askQuit(false)
		self:setQuit(false)
		local res = self:_call("quitMatch")
		if not (res and res.ok) and self.mode == "match" then
			self:setQuit(true)
		end
	end)
	no.Activated:Connect(function()
		self.ctx.fx:play("click")
		self:_askQuit(false)
	end)
	dim.Activated:Connect(function()
		self:_askQuit(false)
	end)
	self.quitAsk = dim
end

function UI:setQuit(on: boolean)
	self.quitOn = on
	if self.quitBtn then
		self.quitBtn.Visible = on and self.mode == "match" and not (self.results and self.results.Visible)
	end
	if not on then
		self:_askQuit(false)
	end
	-- KO の おしらせは 退会ボタンの 下へ
	if self.feed and self.mode ~= "lobby" then
		self.feed.Position = UDim2.new(1, -12, 0, (self.quitBtn and self.quitBtn.Visible) and self.top + 44 or self.top)
	end
end

function UI:_askQuit(on: boolean)
	if not self.quitAsk then
		return
	end
	if on then
		local story = self.matchKind == "story"
		self.quitAskText.Text = Lang.t(story and "このステージはクリアになりません。\nロビーにもどります" or "報酬なし・ランクBP -5 になります。\nあいた席にはNPCが入ります")
	end
	self.quitAsk.Visible = on
end

-- 退会した 人だけの リザルト（ほうび なし）
function UI:_quitResults(info: any)
	local row = (info.rows or {})[1] or {}
	self:_showRes({
		title = "QUIT",
		sub = Lang.f("%s ・ %s", info.stageName or "", Lang.t("途中でやめました（報酬なし）")),
		stats = { { "KO", row.kos or 0 }, { "落ちた回数", row.falls or 0 } },
		note = "OKを押すとロビーにもどります",
		job = row.job,
		name = row.name,
	})
end

-- 観戦中（ストックが なくなった あと）：下に 帯 ＋「ロビーへ戻る」
function UI:setSpectate(on: boolean)
	if on then
		-- 観戦中は「ロビーへ戻る」が あるので 退会ボタンは しまう
		self:setQuit(false)
	end
	local sp = self.spectateUi
	if not sp and on then
		-- おしらせ（上の まん中）の 下。レイドの HP バー・タイマーとも かさならない
		sp = new("Frame", { Name = "Spectate", Size = UDim2.fromOffset(420, 64), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, self.top + 110), BackgroundColor3 = INK, BackgroundTransparency = 0.2, ZIndex = 15 }, self.gui)
		corner(sp, 14)
		stroke(sp, 3, rgb(160, 160, 190))
		autoScale(sp, 720, 0.6, 1)
		local eye = new("Frame", { Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), BackgroundColor3 = RED, ZIndex = 16 }, sp)
		corner(eye, 7)
		label(sp, { Size = UDim2.new(1, -230, 0, 30), Position = UDim2.fromOffset(38, 6), Text = "観戦中", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 16 })
		label(sp, { Size = UDim2.new(1, -230, 0, 20), Position = UDim2.fromOffset(38, 38), Text = "試合が終わるまで見ていよう", Font = JP2, TextColor3 = rgb(200, 200, 225), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 16 })
		local b = button(sp, "ロビーへ戻る", GREY, { Size = UDim2.fromOffset(180, 48), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), ZIndex = 16 })
		b.Activated:Connect(function()
			self.ctx.fx:play("click")
			self:setSpectate(false)
			self:_call("leaveSpectate")
		end)
		task.spawn(function()
			while sp.Parent do
				eye.BackgroundTransparency = (math.floor(os.clock() * 2) % 2 == 0) and 0 or 0.7
				task.wait(0.25)
			end
		end)
		self.spectateUi = sp
	end
	if sp then
		sp.Visible = on
	end
end

-- さいしょに タイトルを 見せて、すこししたら けす
function UI:introTitle()
	self.title.Visible = true
	task.delay(6, function()
		self.title.Visible = false
	end)
end

function UI:setCoins(n: number)
	self.coin.Text = tostring(n)
	if self.shopWin and self.shopWin.Visible then
		self:refreshShop()
	end
end

-- startIn … カウントダウンの あいだは へらさず 満タンの まま 見せる
function UI:setTimer(seconds: number, startIn: number?)
	self.timerEnds = os.clock() + seconds + (startIn or 0)
	self.timerFull = seconds
	self.timerStart = os.clock() + (startIn or 0)
	self:_tickTimer()
end

function UI:_tickTimer()
	if self.raid then
		self.raid:tick()
	end
	if self.farm then
		self.farm:tick()
	end
	self:_tickPower()
	if not self.timer.Visible then
		return
	end
	local s = math.max(0, math.ceil(self.timerEnds - os.clock()))
	if self.timerStart and os.clock() < self.timerStart then
		s = math.ceil(self.timerFull or s)
	end
	self.timerText.Text = ("%d:%02d"):format(s // 60, s % 60)
	-- のこり 10秒：赤く ドクン
	self.timerText.Rotation = s <= 10 and s > 0 and ((os.clock() * 2) % 1 < 0.5 and 4 or -4) or 0
	self.timerText.TextColor3 = s <= 10 and rgb(255, 80, 80) or Color3.new(1, 1, 1)
end

-- コンボの かず（じぶんが つないだ とき）
function UI:combo(n: number)
	local c = self.comboUi
	if not c then
		local fr = new("Frame", { Size = UDim2.fromOffset(220, 90), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -24, 0.38, 0), BackgroundTransparency = 1, Visible = false, ZIndex = 18 }, self.gui)
		autoScale(fr, 700, 0.6, 1)
		local num = label(fr, { Size = UDim2.new(0.55, 0, 1, 0), Text = "2", Font = EN, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 1, ZIndex = 19 })
		new("UIStroke", { Thickness = 4, Color = INK }, num)
		local hit = label(fr, { Size = UDim2.new(0.45, -4, 0.55, 0), Position = UDim2.new(0.55, 4, 0.35, 0), Text = "HIT!", Font = EN, TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 1, Rotation = -6, ZIndex = 19 })
		new("UIStroke", { Thickness = 3, Color = INK }, hit)
		local sc = new("UIScale", { Name = "Pop" }, num)
		c = { fr = fr, num = num, sc = sc, seq = 0 }
		self.comboUi = c
	end
	c.seq += 1
	local my = c.seq
	c.fr.Visible = true
	c.num.Text = tostring(n)
	c.num.TextColor3 = n >= 5 and rgb(255, 90, 90) or (n >= 3 and rgb(255, 170, 40) or YELLOW)
	c.sc.Scale = 1.6
	TweenService:Create(c.sc, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(1.1, function()
		if c.seq == my then
			c.fr.Visible = false
		end
	end)
end

function UI:bigText(text: string, color: Color3?, dur: number?)
	local b = self.big
	b.Text = text
	b.TextColor3 = color or YELLOW
	b.Visible = true
	b.Size = UDim2.fromOffset(900, 240)
	TweenService:Create(b, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(600, 160) }):Play()
	local token = {}
	self.bigToken = token
	task.delay(dur or 0.8, function()
		if self.bigToken == token then
			b.Visible = false
		end
	end)
end

-- すぐ遊ぶの 列（inQueue / count / left）
function UI:setQuickQueue(q: any)
	self.quickIn = q and q.inQueue == true or false
	self.quickAt = os.clock()
	self.quickQ = q
	self:_syncHud()
	self:_tickQuick()
	if self.quickIn and not self.quickLoop then
		self.quickLoop = true
		task.spawn(function()
			while self.quickIn do
				task.wait(0.25)
				self:_tickQuick()
			end
			self.quickLoop = false
		end)
	end
end

function UI:_tickQuick()
	local qp = self.quickBtn
	if not qp then
		return
	end
	local q = self.quickQ
	if self.quickIn and q then
		local left = q.left and math.max(0, math.ceil(q.left - (os.clock() - (self.quickAt or 0)))) or 0
		qp.Text = Lang.f("さがし中… %d秒（やめる）", left)
		if self.phoneQuickSub then
			self.phoneQuickSub.Text = Lang.f("さがし中… %d秒（やめる）", left)
		end
	else
		qp.Text = "すぐ遊ぶ ▶"
		if self.phoneQuickSub then
			self.phoneQuickSub.Text = "人が足りなくても NPCで すぐ対戦"
		end
	end
end

-- はじめての 人だけ「まずは ここ！」
function UI:setNewbie(on: boolean)
	on = on and not (self.guide and self.guide:active()) -- はじめての道の あいだは そちらで 案内する
	self.newbie = on
	self:_syncHud()
	if self.quickHint then
		self.quickHint.Visible = on
	end
end

function UI:notice(text: string, icon: string?)
	self.toast.Text = text
	self.toastIcon.Image = icon or ""
	self.toastIcon.Visible = icon ~= nil and icon ~= ""
	self.toastFrame.Visible = true
	local token = {}
	self.toastToken = token
	task.delay(2.5, function()
		if self.toastToken == token then
			self.toastFrame.Visible = false
		end
	end)
end

function UI:error(e: any)
	self:notice(errText(e), Art.UI.ic.warn)
end

function UI:feedKO(info: any)
	local text = info.byName and Lang.f("%sが%sをKO！", info.byName, info.name) or Lang.f("%sが場外へ…", info.name)
	local fr = new("Frame", { Size = UDim2.fromOffset(300, 30), BackgroundColor3 = rgb(30, 15, 50), BackgroundTransparency = 0.15, LayoutOrder = -math.floor(os.clock() * 10) }, self.feed)
	corner(fr, 8)
	stroke(fr, 2)
	image(fr, info.byName and Art.UI.ic.ko or Art.UI.ic.fall, { Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(4, 0) })
	label(fr, { Size = UDim2.new(1, -42, 1, -6), Position = UDim2.fromOffset(36, 3), Text = text, Font = JP2 })
	task.delay(4, function()
		fr:Destroy()
	end)
	local items = {}
	for _, c in self.feed:GetChildren() do
		if c:IsA("Frame") then
			table.insert(items, c)
		end
	end
	if #items > 5 then
		table.sort(items, function(a, b)
			return a.LayoutOrder > b.LayoutOrder
		end)
		items[1]:Destroy()
	end
end

return UI

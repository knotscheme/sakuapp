--!strict
-- チームの まど（ランキングの「チーム」タブ）：入って いない ときは さがす・作る、入って いる ときは 仲間と 今週の 順位
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local ClanConfig = require(Config:WaitForChild("ClanConfig"))
local JobConfig = require(Config:WaitForChild("JobConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local Style = require(script.Parent:WaitForChild("Style"))

local rgb, new, corner, stroke, label, image, button = Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image, Style.button
local INK, YELLOW, JP2, EN, GREEN = Style.INK, Style.YELLOW, Style.JP2, Style.EN, Style.GREEN
local WHITE, SOFT, RED = Color3.new(1, 1, 1), rgb(215, 205, 235), rgb(190, 50, 60)
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local ERR = {
	LOADING = "読みこみ中… 少し待ってね",
	BUSY = "読みこみ中… 少し待ってね",
	STORE = "うまくつながらなかったよ。少し待ってもう一度試してね",
	BAD_NAME = "チーム名は2〜12文字で入れてね",
	NAME_NG = "その名前は使えないよ。別の名前にしてね",
	IN_CLAN = "もうチームに入っているよ",
	NO_COINS = "コインが足りないよ",
	BAD_CODE = "そのコードのチームは見つからないよ",
	BANNED = "このチームには入れないよ",
	FULL = "このチームは満員だよ",
	NOT_OWNER = "リーダーだけができるよ",
	NO_CLAN = "チームに入っていないよ",
} :: { [string]: string }

local ClanUI = {}
ClanUI.__index = ClanUI

local function emblem(parent: Instance, c: any, size: number, pos: UDim2, z: number): Frame
	local f = new("Frame", { Size = UDim2.fromOffset(size, size), Position = pos, BackgroundColor3 = Color3.fromHex(ClanConfig.Colors[c.col] or ClanConfig.Colors[8]), ZIndex = z }, parent)
	corner(f, math.floor(size * 0.24))
	stroke(f, 2, rgb(235, 205, 130))
	image(f, Art.Type[c.emb] or "", { Size = UDim2.fromScale(0.9, 0.9), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = z + 1 })
	return f
end

local function clear(f: Instance)
	for _, c in f:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

function ClanUI.new(ui: any, pane: Frame): any
	local self: any = setmetatable({ ui = ui, pane = pane, emb = "beast", col = 1 }, ClanUI)
	self.wait = label(pane, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 60), Text = "読みこみ中…", Font = JP2, ZIndex = 42 })
	self:_buildFind()
	self:_buildMake()
	self:_buildMine()
	self:_show(nil)
	return self
end

function ClanUI:_show(page: string?)
	self.page = page
	self.wait.Visible = page == nil
	self.find.Visible = page == "find"
	self.make.Visible = page == "make"
	self.mine.Visible = page == "mine"
end

local function list(parent: Instance, y: number): ScrollingFrame
	local l = new("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -y), Position = UDim2.fromOffset(0, y), BackgroundTransparency = 1, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, ZIndex = 42 }, parent)
	new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, l)
	new("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 9) }, l)
	return l
end

local function box(parent: Instance, hint: string, props: any): TextBox
	local b = new("TextBox", { BackgroundColor3 = WHITE, TextColor3 = INK, PlaceholderText = hint, PlaceholderColor3 = rgb(140, 130, 160), Text = "", Font = JP2, TextScaled = true, ClearTextOnFocus = false, ZIndex = 43 }, parent)
	for k, v in props do
		(b :: any)[k] = v
	end
	corner(b, 10)
	stroke(b, 2)
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7) }, b)
	return b
end

-- ごほうびの 1行（1〜3位の ダイヤ・参加の コイン）
local function prizes(parent: Instance, y: number)
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, y), BackgroundColor3 = rgb(34, 24, 58), ZIndex = 42 }, parent)
	corner(row, 10)
	for i = 1, 4 do
		local c = new("Frame", { Size = UDim2.new(0.25, -4, 1, 0), Position = UDim2.new((i - 1) / 4, 4, 0, 0), BackgroundTransparency = 1, ZIndex = 42 }, row)
		label(c, { Size = UDim2.new(0.5, -4, 0, 20), Position = UDim2.fromOffset(4, 7), Text = i < 4 and Lang.f("%d位", i) or "参加", AutoLocalize = i == 4, TextColor3 = YELLOW, TextXAlignment = RIGHT, ZIndex = 43 })
		image(c, i < 4 and Art.Dia.one or Art.Icon.coin, { Size = UDim2.fromOffset(26, 26), Position = UDim2.new(0.5, 4, 0, 4), ZIndex = 43 })
		label(c, { Size = UDim2.new(0.5, -36, 0, 20), Position = UDim2.new(0.5, 33, 0, 7), Text = tostring(i < 4 and ClanConfig.Prizes[i] or ClanConfig.Join), AutoLocalize = false, Font = EN, TextXAlignment = LEFT, ZIndex = 43 })
	end
end

----------------------------------------------------------------- さがす
function ClanUI:_buildFind()
	local f = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 41 }, self.pane)
	self.find = f
	label(f, { Size = UDim2.new(1, 0, 0, 22), Text = "チームに入ると、仲間のBPの合計で毎週競えるよ", Font = JP2, TextColor3 = SOFT, ZIndex = 42 })
	prizes(f, 26)
	local mk = button(f, "チームを作る", GREEN, { Size = UDim2.new(0.4, -5, 0, 46), Position = UDim2.fromOffset(0, 68), ZIndex = 43 })
	Style.icon(mk, Art.UI.ic.friends or Art.UI.ic.star)
	mk.Activated:Connect(function()
		self.ui.ctx.fx:play("click")
		self:_show("make")
	end)
	local code = box(f, "チームコード", { Size = UDim2.new(0.38, -5, 0, 44), Position = UDim2.new(0.4, 5, 0, 69) })
	local go = button(f, "入る", rgb(40, 110, 200), { Size = UDim2.new(0.22, -5, 0, 46), Position = UDim2.new(0.78, 5, 0, 68), ZIndex = 43 })
	go.Activated:Connect(function()
		self.ui.ctx.fx:play("click")
		if code.Text ~= "" then
			self:_do("ClanJoin", code.Text)
		end
	end)
	self.findList = list(f, 122)
end

----------------------------------------------------------------- 作る
function ClanUI:_buildMake()
	local f = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 41 }, self.pane)
	self.make = f
	local show = new("Frame", { Size = UDim2.fromOffset(92, 92), Position = UDim2.fromOffset(4, 4), BackgroundTransparency = 1, ZIndex = 42 }, f)
	label(f, { Size = UDim2.new(1, -120, 0, 22), Position = UDim2.fromOffset(112, 4), Text = "チーム名（2〜12文字）", Font = JP2, TextColor3 = SOFT, TextXAlignment = LEFT, ZIndex = 42 })
	self.nameBox = box(f, "チーム名", { Size = UDim2.new(1, -116, 0, 54), Position = UDim2.fromOffset(112, 32) })
	local function row(y: number, text: string, h: number, cell: number): Frame
		label(f, { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(4, y), Text = text, Font = JP2, TextColor3 = SOFT, TextXAlignment = LEFT, ZIndex = 42 })
		local r = new("Frame", { Size = UDim2.new(1, -4, 0, h), Position = UDim2.fromOffset(4, y + 26), BackgroundTransparency = 1, ZIndex = 42 }, f)
		new("UIGridLayout", { CellSize = UDim2.fromOffset(cell, cell), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, r)
		return r
	end
	local embs, cols = {}, {}
	local function refresh()
		clear(show)
		emblem(show, { emb = self.emb, col = self.col }, 88, UDim2.fromOffset(2, 2), 43)
		for id, b in embs do
			Style.mark(b, id == self.emb, 16, 3)
		end
		for i, b in cols do
			Style.mark(b, i == self.col, 16, 3)
		end
	end
	local er = row(108, "マーク", 124, 58)
	for i, j in JobConfig.List do
		local b = new("ImageButton", { BackgroundColor3 = rgb(50, 38, 78), AutoButtonColor = false, Image = Art.Type[j.Id] or "", LayoutOrder = i, ZIndex = 43 }, er)
		corner(b, 12)
		embs[j.Id] = b
		b.Activated:Connect(function()
			self.ui.ctx.fx:play("click")
			self.emb = j.Id
			refresh()
		end)
	end
	local cr = row(268, "色", 46, 44)
	for i, h in ClanConfig.Colors do
		local b = new("TextButton", { BackgroundColor3 = Color3.fromHex(h), AutoButtonColor = false, Text = "", LayoutOrder = i, ZIndex = 43 }, cr)
		corner(b, 12)
		cols[i] = b
		b.Activated:Connect(function()
			self.ui.ctx.fx:play("click")
			self.col = i
			refresh()
		end)
	end
	refresh()
	local back = button(f, "もどる", rgb(90, 80, 120), { Size = UDim2.new(0.3, -5, 0, 50), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), ZIndex = 43 })
	back.Activated:Connect(function()
		self.ui.ctx.fx:play("click")
		self:_show("find")
	end)
	local ok = button(f, Lang.f("作る（%dコイン）", ClanConfig.Cost), GREEN, { Size = UDim2.new(0.7, -5, 0, 50), AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), ZIndex = 43 })
	Style.icon(ok, Art.Icon.coin)
	ok.Activated:Connect(function()
		self.ui.ctx.fx:play("click")
		if not ClanConfig.name(self.nameBox.Text) then
			self.ui:notice(ERR.BAD_NAME, Art.UI.ic.warn)
			return
		end
		self:_do("ClanCreate", self.nameBox.Text, self.emb, self.col)
	end)
end

----------------------------------------------------------------- じぶんの チーム
function ClanUI:_buildMine()
	local f = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 41 }, self.pane)
	self.mine = f
	local card = new("Frame", { Size = UDim2.new(1, 0, 0, 92), BackgroundColor3 = WHITE, ZIndex = 42 }, f)
	corner(card, 14)
	stroke(card, 3, rgb(190, 150, 60))
	new("UIGradient", { Rotation = 20, Color = ColorSequence.new(rgb(84, 62, 130), rgb(34, 24, 58)) }, card)
	self.em = new("Frame", { Size = UDim2.fromOffset(72, 72), Position = UDim2.fromOffset(12, 10), BackgroundTransparency = 1, ZIndex = 43 }, card)
	self.name = label(card, { Size = UDim2.new(1, -310, 0, 36), Position = UDim2.fromOffset(98, 10), Text = "", AutoLocalize = false, TextXAlignment = LEFT, ZIndex = 43 })
	self.codeText = label(card, { Size = UDim2.new(1, -310, 0, 24), Position = UDim2.fromOffset(98, 54), Text = "", AutoLocalize = false, Font = JP2, TextColor3 = rgb(170, 245, 170), TextXAlignment = LEFT, ZIndex = 43 })
	self.place = label(card, { Size = UDim2.fromOffset(196, 36), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 8), Text = "", TextColor3 = YELLOW, TextXAlignment = RIGHT, ZIndex = 43 })
	new("UIStroke", { Thickness = 3, Color = INK }, self.place)
	self.sub = label(card, { Size = UDim2.fromOffset(196, 20), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 46), Text = "", AutoLocalize = false, Font = JP2, TextXAlignment = RIGHT, ZIndex = 43 })
	self.left = label(card, { Size = UDim2.fromOffset(196, 18), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 68), Text = "", AutoLocalize = false, Font = JP2, TextColor3 = SOFT, TextXAlignment = RIGHT, ZIndex = 43 })
	prizes(f, 100)
	-- 仲間 ／ 順位
	self.tabs = {}
	for i, t in { "仲間", "チーム順位" } do
		local b = Style.roundButton(f, t, rgb(60, 45, 90), { Size = UDim2.new(0.34, -5, 0, 32), Position = UDim2.new((i - 1) * 0.34, 0, 0, 142), ZIndex = 43 })
		b.Activated:Connect(function()
			self.ui.ctx.fx:play("click")
			self:_tab(i)
		end)
		self.tabs[i] = b
	end
	local lv = Style.roundButton(f, "チームを出る", rgb(110, 60, 80), { Size = UDim2.new(0.28, -5, 0, 32), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 142), ZIndex = 43 })
	self.leaveBtn = lv
	self:_twice(lv, "チームを出る", "本当に出る？", function()
		self:_do("ClanLeave")
	end)
	self.members = list(f, 180)
	self.topList = list(f, 180)
	self:_tab(1)
end

-- まちがい ぼうし：2回 おすと 実行
function ClanUI:_twice(b: TextButton, text: string, ask: string, fn: () -> ())
	local at = -10
	b.Activated:Connect(function()
		self.ui.ctx.fx:play("click")
		if os.clock() - at < 3 then
			at = -10
			b.Text = text
			fn()
			return
		end
		at = os.clock()
		b.Text = ask
		task.delay(3, function()
			if b.Parent and os.clock() - at >= 2.9 then
				b.Text = text
			end
		end)
	end)
end

function ClanUI:_tab(i: number)
	self.members.Visible, self.topList.Visible = i == 1, i == 2
	for k, b in self.tabs do
		b.BackgroundColor3 = k == i and rgb(214, 150, 30) or rgb(60, 45, 90)
	end
end

-- チームの 1行
function ClanUI:_clanRow(parent: Instance, i: number, c: any, mine: boolean, join: boolean)
	local r = new("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = mine and rgb(90, 60, 140) or Style.ROW, LayoutOrder = i, ZIndex = 43 }, parent)
	corner(r, 12)
	stroke(r, mine and 3 or 2, mine and YELLOW or INK)
	label(r, { Size = UDim2.fromOffset(34, 28), Position = UDim2.fromOffset(6, 12), Text = c.place and tostring(c.place) or "-", AutoLocalize = false, Font = EN, TextColor3 = c.place and c.place <= 3 and YELLOW or WHITE, ZIndex = 44 })
	emblem(r, c, 40, UDim2.fromOffset(48, 6), 44)
	label(r, { Size = UDim2.new(0.5, -100, 0, 26), Position = UDim2.fromOffset(98, 13), Text = c.name, AutoLocalize = false, Font = JP2, TextXAlignment = LEFT, ZIndex = 44 })
	label(r, { Size = UDim2.new(0.14, 0, 0, 22), Position = UDim2.new(0.5, 2, 0, 15), Text = ("%d/%d"):format(c.n, ClanConfig.Max), AutoLocalize = false, Font = EN, TextColor3 = SOFT, ZIndex = 44 })
	label(r, { Size = UDim2.new(0.18, 0, 0, 24), Position = UDim2.new(0.64, 0, 0, 14), Text = c.pts .. " BP", AutoLocalize = false, Font = EN, TextColor3 = YELLOW, TextXAlignment = RIGHT, ZIndex = 44 })
	if join and c.n < ClanConfig.Max then
		local b = button(r, "入る", rgb(40, 110, 200), { Size = UDim2.new(0.15, 0, 0, 40), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), ZIndex = 44 })
		b.Activated:Connect(function()
			self.ui.ctx.fx:play("click")
			self:_do("ClanJoin", c.id)
		end)
	end
end

function ClanUI:_memberRow(i: number, m: any, owner: number)
	local my = self.ui.ctx.myId
	local r = new("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = m.id == my and rgb(90, 60, 140) or Style.ROW, LayoutOrder = i, ZIndex = 43 }, self.members)
	corner(r, 12)
	stroke(r, 2, m.id == my and YELLOW or INK)
	image(r, ("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48"):format(m.id or 0), { Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(6, 4), ZIndex = 44 })
	label(r, { Size = UDim2.new(0.44, -54, 0, 26), Position = UDim2.fromOffset(50, 9), Text = m.name, AutoLocalize = false, Font = JP2, TextXAlignment = LEFT, ZIndex = 44 })
	if m.id == owner then
		image(r, Art.Icon.crown, { Size = UDim2.fromOffset(28, 28), Position = UDim2.new(0.44, 4, 0, 8), ZIndex = 44 })
	end
	label(r, { Size = UDim2.new(0.24, 0, 0, 24), Position = UDim2.new(0.52, 0, 0, 10), Text = m.pts .. " BP", AutoLocalize = false, Font = EN, TextColor3 = YELLOW, TextXAlignment = RIGHT, ZIndex = 44 })
	if owner == my and m.id ~= my then
		local b = Style.roundButton(r, "外す", RED, { Size = UDim2.new(0.18, 0, 0, 32), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), ZIndex = 44 })
		self:_twice(b, "外す", "本当に？", function()
			self:_do("ClanKick", m.id)
		end)
	end
end

function ClanUI:_do(name: string, ...)
	if self.busy then
		return
	end
	self.busy = true
	local res = self.ui:_call("clan", name, ...)
	self.busy = false
	if res and res.ok then
		if name ~= "ClanInfo" then
			self.ui.ctx.fx:play("cheer", 1, 0.6)
		end
		self:fill(res.info)
	elseif res then
		self.ui:notice(ERR[res.err] or ERR.STORE, Art.UI.ic.warn)
	end
end

function ClanUI:open()
	if not self.info then
		self:_show(nil)
	end
	task.spawn(self._do, self, "ClanInfo")
end

function ClanUI:fill(info: any)
	self.info = info
	if not info then
		self:_show(nil)
		return
	end
	clear(self.findList)
	clear(self.members)
	clear(self.topList)
	local me = info.mine
	if me then
		clear(self.em)
		emblem(self.em, me, 70, UDim2.fromOffset(1, 1), 43)
		self.name.Text = me.name
		self.codeText.Text = Lang.f("コード %s ・ %d/%d人", me.id, me.n, ClanConfig.Max)
		self.place.Text = me.place and Lang.f("%d位", me.place) or "まだ順位なし"
		self.sub.Text = me.pts .. " BP"
		local need = ClanConfig.Games - (info.games or 0)
		local s = math.max(0, info.ends or 0)
		self.left.Text = need > 0 and Lang.f("あと%d試合で報酬の対象", need) or s >= 86400 and Lang.f("終了まで %d日", math.ceil(s / 86400)) or Lang.f("終了まで %d時間", math.max(1, math.ceil(s / 3600)))
		for i, m in me.members or {} do
			self:_memberRow(i, m, me.owner)
		end
		for i, c in info.top or {} do
			self:_clanRow(self.topList, i, c, c.id == me.id, false)
		end
		self:_show("mine")
		return
	end
	local n, seen = 0, {}
	for _, group in { info.top or {}, info.near or {} } do
		for _, c in group do
			if not seen[c.id] then
				seen[c.id] = true
				n += 1
				self:_clanRow(self.findList, c.place or 100 + n, c, false, true)
			end
		end
	end
	if n == 0 then
		label(self.findList, { Size = UDim2.new(1, 0, 0, 40), Text = "まだチームがないよ。最初のチームを作ろう！", Font = JP2, ZIndex = 43 })
	end
	if self.page ~= "make" then
		self:_show("find")
	end
end

return ClanUI

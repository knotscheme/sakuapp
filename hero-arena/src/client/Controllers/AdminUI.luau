--!strict
-- 管理者メニュー（設定の 中から）と、みんなに 見える 拡声器の おび
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local DropConfig = require(Shared:WaitForChild("Config"):WaitForChild("DropConfig"))
local Style = require(script.Parent:WaitForChild("Style"))

local rgb, new, corner, stroke, label, image, button = Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image, Style.button
local INK, YELLOW, JP2, GREEN, PURPLE, GREY = Style.INK, Style.YELLOW, Style.JP2, Style.GREEN, Style.PURPLE, Style.GREY
local WHITE = Color3.new(1, 1, 1)
local LEFT = Enum.TextXAlignment.Left
local RED, GOLD = rgb(200, 44, 66), rgb(255, 214, 110)

local ERR = {
	NOT_ADMIN = "管理者だけが使えるよ",
	NOT_OWNER = "管理者を変えられるのは、ゲームの持ち主だけだよ",
	NO_USER = "その名前の人が見つからないよ",
	ALREADY = "その人は、もう管理者だよ",
	ALREADY_ALL = "その人は、もう全開放されているよ",
	FULL_GIFT = "プレゼントは200人までだよ",
	FULL_ADMIN = "管理者は20人までだよ",
	SAVE_FAIL = "保存できなかった。もう一度試してね",
	BAD_TEXT = "文字は1〜80文字で入れてね",
	NO_FILTER = "今は送れなかった。もう一度試してね",
	NO_SEND = "このサーバーだけに届いたよ。他のサーバーには送れなかった",
}

local AdminUI = {}
AdminUI.__index = AdminUI

local function input(parent: Instance, hint: string, props: any): TextBox
	props.BackgroundColor3, props.TextColor3, props.PlaceholderText, props.PlaceholderColor3 = WHITE, INK, hint, rgb(140, 130, 160)
	props.Text, props.Font, props.TextScaled, props.ClearTextOnFocus, props.ZIndex = "", JP2, true, false, 43
	local b = new("TextBox", props, parent)
	corner(b, 10)
	stroke(b, 3)
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9) }, b)
	return b
end

function AdminUI.new(ui: any)
	local self: any = setmetatable({ ui = ui, says = {}, all = false, secs = DropConfig.RainTime }, AdminUI)
	local win, body = Style.window(ui.gui, "管理者メニュー", 700, 450, Art.UI.res.star)
	self.win = win
	-- 拡声器
	local box = input(body, "みんなに伝えたいこと", { Size = UDim2.new(1, -312, 0, 50), Position = UDim2.fromOffset(4, 4) })
	self.sayBox = box
	local scope = button(body, "", PURPLE, { Size = UDim2.fromOffset(170, 50), Position = UDim2.new(1, -300, 0, 4), ZIndex = 43 })
	self.scope = scope
	scope.Activated:Connect(function()
		ui.ctx.fx:play("click")
		self.all = not self.all
		self:_scope()
	end)
	self:_scope()
	local send = button(body, "送る", YELLOW, { Size = UDim2.fromOffset(118, 50), Position = UDim2.new(1, -122, 0, 4), ZIndex = 43 })
	send.Activated:Connect(function()
		ui.ctx.fx:play("click")
		if box.Text ~= "" and self:_do("say", string.sub(box.Text, 1, 400), self.all) then
			box.Text = ""
			ui:notice("みんなに送ったよ", Art.UI.ic.check)
		end
	end)
	-- イベント
	local grid = new("Frame", { Size = UDim2.new(1, 0, 0, 122), Position = UDim2.fromOffset(0, 66), BackgroundTransparency = 1, ZIndex = 42 }, body)
	new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -8, 0, 56), CellPadding = UDim2.fromOffset(10, 9), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	self.btns = {}
	for i, e in {
		{ "coin", "コインの雨", rgb(214, 150, 30), Art.Icon.coin },
		{ "dia", "ダイヤの雨", rgb(70, 130, 220), Art.Dia.one },
		{ "fire", "花火", rgb(220, 70, 110), Art.UI.ic.star2 },
		{ "giant", "みんな巨大化", rgb(60, 160, 80), Art.UI.ic.dna },
		{ "hit", "", GREY, Art.UI.ic.ko },
		{ "time", "", PURPLE, Art.UI.ic.stopwatch },
	} do
		local b = button(grid, e[2], e[3], { LayoutOrder = i, ZIndex = 43 })
		Style.icon(b, e[4])
		b.Activated:Connect(function()
			ui.ctx.fx:play("click")
			if e[1] == "time" then -- 雨の 長さを えらぶ
				local i = table.find(DropConfig.Times, self.secs) or 0
				self.secs = DropConfig.Times[i % #DropConfig.Times + 1]
				self:_time()
				return
			end
			if self:_do(e[1], (e[1] == "coin" or e[1] == "dia") and tostring(self.secs) or nil) and e[1] ~= "hit" then
				win.Visible = false -- ロビーが 見える ように
			end
		end)
		self.btns[e[1]] = b
	end
	self:_time()
	-- 管理者の 追加・外す
	local head = label(body, { Size = UDim2.new(1, -8, 0, 26), Position = UDim2.fromOffset(4, 196), Text = "管理者", TextColor3 = YELLOW, TextXAlignment = LEFT, ZIndex = 43 })
	new("UIStroke", { Thickness = 2, Color = INK }, head)
	self.head = head
	-- 持ち主だけ：下の らんを「管理者」と「全開放をプレゼント」で きりかえる
	self.mode, self.tabs = "admin", {}
	for i, t in { { "admin", "管理者" }, { "gift", "全開放をプレゼント" } } do
		local b = Style.roundButton(body, t[2], GREY, { Size = UDim2.fromOffset(i == 1 and 150 or 250, 32), Position = UDim2.fromOffset(i == 1 and 4 or 162, 192), ZIndex = 43 })
		b.Activated:Connect(function()
			ui.ctx.fx:play("click")
			self.mode = t[1]
			self.nameBox.Text = ""
			self:fill(self.info)
		end)
		self.tabs[t[1]] = b
	end
	local own = new("Frame", { Size = UDim2.new(1, 0, 0, 48), Position = UDim2.fromOffset(0, 226), BackgroundTransparency = 1, ZIndex = 42 }, body)
	self.own = own
	local nb = input(own, "追加する人のユーザー名", { Size = UDim2.new(1, -230, 0, 46), Position = UDim2.fromOffset(4, 0) })
	nb.AutoLocalize = false
	self.nameBox = nb
	local add = button(own, "さがす", GREEN, { Size = UDim2.fromOffset(210, 46), Position = UDim2.new(1, -214, 0, 0), ZIndex = 43 })
	self.addBtn = add
	nb:GetPropertyChangedSignal("Text"):Connect(function()
		self:_found(nil)
	end)
	add.Activated:Connect(function()
		ui.ctx.fx:play("click")
		if self.found then
			local who = self.found
			nb.Text = ""
			self:_give(who)
		elseif nb.Text ~= "" then
			local res = self:_do(self.mode == "gift" and "findg" or "find", string.sub(nb.Text, 1, 60))
			if res then
				self:_found(res.found)
			end
		end
	end)
	local list = new("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -282), Position = UDim2.fromOffset(0, 282), BackgroundTransparency = 1, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, ZIndex = 42 }, body)
	new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 8) }, list)
	self.list = list
	self:_buildBand()
	self:fill({ owner = false, list = {}, people = {}, hit = false })
	return self
end

function AdminUI:_time()
	self.btns.time.Text = Lang.f("雨の時間 %d秒", self.secs)
end

function AdminUI:_scope()
	self.scope.Text = self.all and "全サーバー" or "このサーバー"
	self.scope.BackgroundColor3 = self.all and RED or PURPLE
end

-- みつけた 人を いちど 見せて から 足す（まちがい ぼうし）
-- いまの らんに 足す：管理者 か 全開放の プレゼント
function AdminUI:_give(who: any)
	local gift = self.mode == "gift"
	if self:_do(gift and "gift" or "add", who.id) then
		self.ui:notice(Lang.f(gift and "@%sに全開放をプレゼントしたよ" or "@%sを管理者にしたよ", who.name), Art.UI.ic.check)
	end
end

function AdminUI:_found(who: any)
	self.found = who
	self.addBtn.Text = who and Lang.f(self.mode == "gift" and "@%sにプレゼント" or "@%sを追加", who.name) or "さがす"
	self.addBtn.BackgroundColor3 = who and rgb(230, 150, 30) or GREEN
end

function AdminUI:_do(act: string, a: string?, all: boolean?): any
	if self.busy then
		return nil
	end
	self.busy = true
	local res = self.ui:_call("adminDo", act, a, all)
	self.busy = false
	if not res or not res.ok then
		local e = res and res.err
		self.ui:notice(e == "WAIT" and Lang.f("あと%d秒待ってね", res.left or 1) or ERR[e] or "できなかった", Art.UI.ic.warn)
		return nil
	end
	if res.info then
		self:fill(res.info)
	end
	return res
end

function AdminUI:fill(info: any)
	local h = self.btns.hit
	h.Text = info.hit and "攻撃でコイン ON" or "攻撃でコイン OFF"
	h.BackgroundColor3 = info.hit and GREEN or GREY
	self.info = info
	self.own.Visible = info.owner
	self.head.Visible = not info.owner
	local gift = info.owner and self.mode == "gift"
	for k, b in self.tabs do
		b.Visible = info.owner
		b.BackgroundColor3 = k == self.mode and PURPLE or GREY
	end
	self.nameBox.PlaceholderText = gift and "プレゼントする人のユーザー名" or "追加する人のユーザー名"
	for _, c in self.list:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local n = 0
	local function row(text: string, act: string?, color: Color3?, fn: (() -> ())?)
		n += 1
		local r = new("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Style.ROW, LayoutOrder = n, ZIndex = 43 }, self.list)
		corner(r, 10)
		stroke(r, 2)
		label(r, { Size = UDim2.new(1, -150, 0, 24), Position = UDim2.fromOffset(12, 8), Text = text, AutoLocalize = false, Font = JP2, TextXAlignment = LEFT, ZIndex = 44 })
		if act and fn then
			local b = Style.roundButton(r, act, color or PURPLE, { Size = UDim2.fromOffset(116, 30), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), ZIndex = 44 })
			b.Activated:Connect(function()
				self.ui.ctx.fx:play("click")
				-- 2回 おして きまる
				if not b:GetAttribute("Sure") then
					b:SetAttribute("Sure", true)
					b.Text = "本当に？"
					task.delay(3, function()
						if b.Parent then
							b:SetAttribute("Sure", nil)
							b.Text = act
						end
					end)
					return
				end
				fn()
			end)
		end
	end
	for _, a in gift and info.gifts or info.list do
		row("@" .. a.name, info.owner and "外す" or nil, RED, function()
			if self:_do(gift and "ungift" or "del", a.id) and gift then
				self.ui:notice("リストから外したよ。もう開いた分は残るよ", Art.UI.ic.check)
			end
		end)
	end
	-- 持ち主には、いま いる 人も ならべる（なまえを うたずに 足せる）
	if info.owner then
		for _, p in info.people do
			if not (gift and p.gift) then
				row(p.show .. " (@" .. p.name .. ")", gift and "プレゼント" or "追加", GREEN, function()
					self:_give(p)
				end)
			end
		end
	end
	self.rows = n
end

function AdminUI:open()
	self.ui:open(self.win)
	task.spawn(function()
		self:_do("info")
	end)
end

----------------------------------------------------------------- 拡声器の おび
function AdminUI:_buildBand()
	local ui = self.ui
	local b = new("Frame", { Name = "AdminBand", Size = UDim2.fromOffset(620, 78), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70), BackgroundColor3 = WHITE, Visible = false, ZIndex = 80 }, ui.gui)
	corner(b, 14)
	stroke(b, 3, GOLD)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(196, 36, 58), rgb(92, 10, 38)) }, b)
	self.bandScale = new("UIScale", {}, b)
	image(b, Art.UI.res.star, { Size = UDim2.fromOffset(54, 52), Position = UDim2.fromOffset(12, 13), ZIndex = 81 })
	self.bandName = label(b, { Size = UDim2.new(1, -90, 0, 20), Position = UDim2.fromOffset(76, 7), Text = "", AutoLocalize = false, Font = JP2, TextColor3 = GOLD, TextXAlignment = LEFT, ZIndex = 81 })
	self.bandText = label(b, { Size = UDim2.new(1, -90, 0, 42), Position = UDim2.fromOffset(76, 29), Text = "", AutoLocalize = false, TextWrapped = true, TextXAlignment = LEFT, ZIndex = 81 })
	self.band = b
end

function AdminUI:say(info: any)
	table.insert(self.says, info)
	if self.saying then
		return
	end
	self.saying = true
	task.spawn(function()
		while self.says[1] do
			local s = table.remove(self.says, 1)
			local vp = workspace.CurrentCamera.ViewportSize
			local base = math.clamp(vp.X / 1000, 0.55, 1.1)
			self.bandName.Text = "ADMIN  " .. tostring(s.n)
			self.bandText.Text = tostring(s.m)
			self.bandScale.Scale = base * 0.6
			self.band.Visible = true
			game:GetService("TweenService"):Create(self.bandScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = base }):Play()
			self.ui.ctx.fx:play("cheer", 1.2, 0.5)
			task.wait(6)
			self.band.Visible = false
			task.wait(0.3)
		end
		self.saying = false
	end)
end

return AdminUI

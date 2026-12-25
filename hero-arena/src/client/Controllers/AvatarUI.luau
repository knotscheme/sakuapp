--!strict
-- アバターショップ：進化アバターを 本物の 動き・技・奥義で 見てから ダイヤで 買う
--  * ロビーから はなれた 小さな 舞台に じぶんの コピーを おいて、カメラを そこへ うつす
--  * 見た目だけ（強さは おなじ）。もっている ものは ここで 切りかえ
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local EvoConfig = require(Shared:WaitForChild("Config"):WaitForChild("EvoConfig"))
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local Mutation = require(Shared:WaitForChild("Mutation"))
local Style = require(script.Parent:WaitForChild("Style"))
local Pose = require(script.Parent:WaitForChild("Pose"))
local DiamondUI = require(script.Parent:WaitForChild("DiamondUI"))

local rgb, new, corner, stroke, label, image, button, autoScale =
	Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image, Style.button, Style.autoScale
local INK, GREEN, YELLOW, PURPLE, GREY = Style.INK, Style.GREEN, Style.YELLOW, Style.PURPLE, Style.GREY
local JP2, EN = Style.JP2, Style.EN
local player = Players.LocalPlayer

local O = Vector3.new(0, 900, 4000) -- 舞台の 床の まんなか
local NEAR, FAR = 17, 36

local AvatarUI = {}
AvatarUI.__index = AvatarUI

function AvatarUI.new(ui: any)
	local self = setmetatable({}, AvatarUI)
	self.ui = ui
	self.evo = true
	self.full = false -- 変身した すがたを 見る（奥義とは べつ）
	self.token = nil :: any
	self.list = {} :: { any }
	for _, k in EvoConfig.Skins do -- シーズン限定（いちばん 上）
		if Mutation.hasEvo(k.Job, k.Id) then
			table.insert(self.list, k)
		end
	end
	for _, e in EvoConfig.List do
		if Mutation.hasEvo(e.Id) and not e.Soon then
			table.insert(self.list, e)
		end
	end
	self.sel = self.list[1] and self.list[1].Id or "beast" -- えらんで いる 見た目
	self.job = self.list[1] and self.list[1].Job or self.sel -- その タイプ
	self:_build()
	return self
end

function AvatarUI:isOpen(): boolean
	return self.root.Visible
end

function AvatarUI:_prof(): any
	return self.ui.ctx.state.profile or {}
end

-- スキンか 進化アバターの せつめい
local function entry(id: string): any
	return EvoConfig.skin(id) or EvoConfig.get(id)
end
-- いま 舞台で 見せる すがた（Mutation.apply の evo）
function AvatarUI:_look(): any
	return self.evo and (EvoConfig.skin(self.sel) and self.sel or true)
end

----------------------------------------------------------------- 画面
function AvatarUI:_build()
	self.gui = new("ScreenGui", { Name = "AvatarUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 21, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	local root = new("Frame", { Name = "Avatar", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, self.gui)
	self.root = root
	-- 左：一覧
	local left = new("Frame", { Size = UDim2.fromOffset(300, 470), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 34, 0.5, 34), BackgroundColor3 = Style.PANEL, ZIndex = 2 }, root)
	corner(left, 14)
	stroke(left, 5)
	Style.panelBg(left, 2)
	autoScale(left, 640, 0.4, 1.1)
	local head = image(left, Art.UI.header, { Size = UDim2.new(1, 34, 0, 70), Position = UDim2.fromOffset(-24, -30), ScaleType = Enum.ScaleType.Stretch, ZIndex = 4 })
	image(head, Art.UI.ic.dna, { Size = UDim2.fromOffset(54, 54), Position = UDim2.fromOffset(16, 4), ZIndex = 5 })
	local ht = label(head, { Size = UDim2.new(1, -130, 0, 38), Position = UDim2.fromOffset(78, 11), Text = "進化アバター", TextStrokeTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 })
	new("UIStroke", { Thickness = 3, Color = INK }, ht)
	local sf = new("ScrollingFrame", { Size = UDim2.new(1, -20, 1, -62), Position = UDim2.fromOffset(10, 50), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 3 }, left)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, sf)
	new("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 4) }, sf)
	self.rows = {}
	for i, e in self.list do
		local jc: any = JobConfig.get(e.Job or e.Id)
		local r = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 74), BackgroundColor3 = Style.ROW, LayoutOrder = i, ZIndex = 3 }, sf)
		corner(r, 12)
		local st = stroke(r, 3)
		image(r, e.Price and Art.SkinFace[e.Id] or e.Job and Art.Skin[e.Id] or Art.Type[e.Id] or "", { Size = UDim2.fromOffset(58, 58), Position = UDim2.fromOffset(6, 8), ZIndex = 4 })
		label(r, { Size = UDim2.new(1, -76, 0, 18), Position = UDim2.fromOffset(70, 6), Text = jc.Name, Font = JP2, TextColor3 = rgb(210, 200, 240), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 })
		label(r, { Size = UDim2.new(1, -76, 0, 24), Position = UDim2.fromOffset(70, 24), Text = e.Name, TextColor3 = e.Color, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 })
		local pr = label(r, { Size = UDim2.new(1, -76, 0, 20), Position = UDim2.fromOffset(70, 49), Text = "", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 })
		r.Activated:Connect(function()
			self.ui.ctx.fx:play("click")
			self:select(e.Id)
		end)
		self.rows[e.Id] = { btn = r, stroke = st, price = pr }
	end
	-- 右：説明・切りかえ・購入
	local right = new("Frame", { Size = UDim2.fromOffset(330, 396), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -30, 0.5, 16), BackgroundColor3 = Style.PANEL, ZIndex = 2 }, root)
	corner(right, 14)
	stroke(right, 5)
	Style.panelBg(right, 2)
	autoScale(right, 640, 0.4, 1.1)
	self.name = label(right, { Size = UDim2.new(1, -24, 0, 42), Position = UDim2.fromOffset(12, 14), Text = "", ZIndex = 3 })
	self.sub = label(right, { Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, 58), Text = "", Font = JP2, TextColor3 = rgb(210, 200, 240), ZIndex = 3 })
	self.desc = label(right, { Size = UDim2.new(1, -28, 0, 66), Position = UDim2.fromOffset(14, 86), Text = "", Font = JP2, TextWrapped = true, ZIndex = 3 })
	Style.cap(self.desc, 19)
	label(right, { Size = UDim2.new(1, -28, 0, 22), Position = UDim2.fromOffset(14, 156), Text = "技の色とエフェクトも変わる・強さは同じ", Font = JP2, TextColor3 = rgb(200, 255, 200), ZIndex = 3 })
	self.tog = {}
	for i, t in { { false, "ノーマル" }, { true, "進化" } } do
		local b = button(right, t[2] :: string, GREY, { Size = UDim2.new(0.5, -18, 0, 46), Position = UDim2.new((i - 1) * 0.5, i == 1 and 14 or 4, 0, 188), ZIndex = 3 })
		b.Activated:Connect(function()
			self.ui.ctx.fx:play("click")
			if self.evo ~= t[1] then
				self.evo = t[1]
				self:refresh()
				self:_dress()
			end
		end)
		self.tog[t[1]] = b
	end
	self.note = label(right, { Size = UDim2.new(1, -28, 0, 44), Position = UDim2.fromOffset(14, 244), Text = "", Font = JP2, TextWrapped = true, TextColor3 = YELLOW, ZIndex = 3 })
	Style.cap(self.note, 17)
	self.buy = button(right, "", GREEN, { Size = UDim2.new(1, -28, 0, 70), Position = UDim2.new(0, 14, 1, -88), ZIndex = 3 })
	self.buy.Activated:Connect(function()
		self:_action()
	end)
	-- フレンドに おくる
	self.gift = button(right, "", PURPLE, { Name = "Gift", Size = UDim2.fromOffset(92, 70), Position = UDim2.new(1, -106, 1, -88), ZIndex = 3 })
	image(self.gift, Art.UI.ic.gift, { Size = UDim2.fromOffset(40, 40), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), ZIndex = 4 })
	Style.cap(label(self.gift, { Size = UDim2.new(1, -10, 0, 20), Position = UDim2.new(0, 5, 1, -26), Text = "贈る", ZIndex = 4 }), 18)
	self.gift.Activated:Connect(function()
		self.ui.ctx.fx:play("click")
		self:_friends()
	end)
	local gf = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(20, 11, 34), Visible = false, Active = true, ZIndex = 6 }, right)
	corner(gf, 14)
	stroke(gf, 4, PURPLE)
	label(gf, { Size = UDim2.new(1, -28, 0, 34), Position = UDim2.fromOffset(14, 14), Text = "誰に贈る？", ZIndex = 7 })
	self.giftNote = label(gf, { Size = UDim2.new(1, -28, 0, 60), Position = UDim2.fromOffset(14, 140), Text = "", Font = JP2, TextWrapped = true, ZIndex = 7 })
	Style.cap(self.giftNote, 19)
	self.giftRows = new("ScrollingFrame", { Size = UDim2.new(1, -28, 1, -136), Position = UDim2.fromOffset(14, 56), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 7 }, gf)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, self.giftRows)
	new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 10) }, self.giftRows)
	local gx = button(gf, "やめる", GREY, { Size = UDim2.new(1, -40, 0, 54), Position = UDim2.new(0, 20, 1, -68), ZIndex = 7 })
	gx.Activated:Connect(function()
		self.ui.ctx.fx:play("click")
		gf.Visible = false
	end)
	self.giftWin = gf
	-- 本当に 買う？
	local ask = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(20, 11, 34), Visible = false, Active = true, ZIndex = 8 }, right)
	corner(ask, 14)
	stroke(ask, 4, YELLOW)
	image(ask, Art.Dia.one, { Size = UDim2.fromOffset(110, 110), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22), ZIndex = 9 })
	self.askText = label(ask, { Size = UDim2.new(1, -32, 0, 84), Position = UDim2.fromOffset(16, 140), Text = "", Font = JP2, TextWrapped = true, ZIndex = 9 })
	Style.cap(self.askText, 23)
	local yes = button(ask, "買う", GREEN, { Size = UDim2.new(1, -40, 0, 62), Position = UDim2.fromOffset(20, 238), ZIndex = 9 })
	yes.Activated:Connect(function()
		self.ui.ctx.fx:play("click")
		if self.giftTo then
			self:_give()
		else
			self:_buy()
		end
	end)
	local no = button(ask, "やめる", GREY, { Size = UDim2.new(1, -40, 0, 54), Position = UDim2.fromOffset(20, 314), ZIndex = 9 })
	no.Activated:Connect(function()
		self.ui.ctx.fx:play("click")
		ask.Visible = false
	end)
	self.ask = ask
	self.askYes = yes
	-- 上：ダイヤ と とじる
	local top = new("Frame", { Size = UDim2.fromOffset(270, 50), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -30, 0, 14), BackgroundTransparency = 1, ZIndex = 5 }, root)
	autoScale(top, 640, 0.5, 1.1)
	local d = new("Frame", { Size = UDim2.fromOffset(170, 42), Position = UDim2.fromOffset(24, 4), BackgroundTransparency = 1, ZIndex = 5 }, top)
	image(d, Art.UI.btn.purple, { Size = UDim2.new(1, 12, 1, 10), Position = UDim2.fromOffset(-2, -4), ScaleType = Enum.ScaleType.Stretch, ZIndex = 5 })
	image(d, Art.Dia.one, { Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(-16, -4), ZIndex = 6 })
	self.dia = label(d, { Size = UDim2.new(1, -50, 1, -8), Position = UDim2.fromOffset(38, 4), Text = "0", Font = EN, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6 })
	DiamondUI.rainbow(self.dia)
	local x = Style.closeButton(top, { Size = UDim2.fromOffset(64, 64), Position = UDim2.new(1, -60, 0, -8), ZIndex = 6 })
	x.Activated:Connect(function()
		self.ui.ctx.fx:play("click")
		self:close()
	end)
	-- 下：技を 見る
	local bar = new("Frame", { Size = UDim2.fromOffset(420, 118), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), BackgroundTransparency = 1, ZIndex = 3 }, root)
	autoScale(bar, 640, 0.42, 1.1)
	-- 2だん（左右の まどに かさならない はば）
	new("UIGridLayout", { CellSize = UDim2.fromOffset(128, 52), CellPadding = UDim2.fromOffset(14, 12), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, bar)
	self.moves = {
		{ "弱攻撃", { "attack", "attack2", "attack3" }, rgb(60, 130, 230) },
		{ "下段攻撃", { "low", "low2" }, rgb(40, 150, 120) },
		{ "スマッシュ", { "side", "upSm", "downSm" }, rgb(230, 120, 40) },
		{ "必殺技", { "special", "special2", "special3" }, PURPLE },
		{ "奥義", { "ult" }, rgb(220, 40, 70) },
	}
	for i, m in self.moves do
		local b = button(bar, m[1], m[3], { Size = UDim2.fromOffset(126, 54), LayoutOrder = i, ZIndex = 3 })
		b.Activated:Connect(function()
			self:_perform({ m[2] })
		end)
	end
	self.fullBtn = button(bar, "変身", GREEN, { Size = UDim2.fromOffset(126, 54), LayoutOrder = 9, ZIndex = 3 })
	self.fullBtn.Activated:Connect(function()
		self:_change()
	end)
	self.toast = label(root, { Size = UDim2.fromOffset(420, 40), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70), Text = "", TextColor3 = YELLOW, Visible = false, ZIndex = 9 })
	autoScale(self.toast, 720, 0.6, 1)
end

function AvatarUI:_say(t: string)
	self.toast.Text = t
	self.toast.Visible = true
	local tk = {}
	self.toastTk = tk
	task.delay(2, function()
		if self.toastTk == tk then
			self.toast.Visible = false
		end
	end)
end

----------------------------------------------------------------- ひらく・とじる
function AvatarUI:open(job: string?)
	local ui = self.ui
	if ui.mode ~= "lobby" or #self.list == 0 then
		return
	end
	ui:closeAll()
	if job and self.rows[job] then
		self.sel, self.job = job, entry(job).Job or job
	end
	self.evo = true
	self.full = false
	self.ask.Visible = false
	self.giftWin.Visible = false
	self.root.Visible = true
	ui.gui.Enabled = false -- うしろの ボタンを おせない ように
	if ui.touch then
		ui.touch.Enabled = false
	end
	pcall(function()
		(GuiService :: any).TouchControlsEnabled = false
	end)
	self:_stage()
	self:_light(true)
	self:_marks(true)
	-- あとから 来た 人の ぶんも
	task.spawn(function()
		while task.wait(1.5) and self.root.Visible do
			self:_marks(true)
		end
	end)
	self:refresh()
	self:_dress(true)
end

-- 頭の 上の 名前・YOU・かこみ線は かべを こえて 見えるので、見せる あいだ 消す
function AvatarUI:_marks(hide: boolean)
	if not hide then
		for d, v in self.hid or {} do
			if d:IsA("Humanoid") then
				d.DisplayDistanceType = v
			else
				(d :: any).Enabled = v
			end
		end
		self.hid = nil
		return
	end
	local hid = self.hid or {}
	self.hid = hid
	for _, d in workspace:GetDescendants() do
		if hid[d] == nil and not (self.folder and d:IsDescendantOf(self.folder)) then
			if d:IsA("Humanoid") then
				hid[d] = d.DisplayDistanceType
				d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			elseif (d:IsA("BillboardGui") or d:IsA("Highlight")) and d.Enabled then
				hid[d] = true
				d.Enabled = false
			end
		end
	end
end

-- 舞台の あかり：白や 銀の 装備が まっしろに とばない ように、見せる あいだだけ 光を おさえる
function AvatarUI:_light(on: boolean)
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if on then
		if self.lit then
			return
		end
		self.lit = { b = Lighting.Brightness, a = Lighting.Ambient, o = Lighting.OutdoorAmbient, e = Lighting.EnvironmentDiffuseScale, i = bloom and bloom.Intensity, t = bloom and bloom.Threshold }
		Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient = 1.1, rgb(104, 104, 120), rgb(112, 112, 130)
		Lighting.EnvironmentDiffuseScale = 0.4
		if bloom then
			bloom.Intensity, bloom.Threshold = 0.1, 3
		end
	elseif self.lit then
		local w = self.lit
		self.lit = nil
		Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient = w.b, w.a, w.o
		Lighting.EnvironmentDiffuseScale = w.e
		if bloom and w.i then
			bloom.Intensity, bloom.Threshold = w.i, w.t
		end
	end
end

function AvatarUI:close()
	if not self.root.Visible then
		return
	end
	self.root.Visible = false
	self.token = nil
	self:_marks(false)
	self:_light(false)
	self.ui.gui.Enabled = true
	if self.ui.touch then
		self.ui.touch.Enabled = true
	end
	pcall(function()
		(GuiService :: any).TouchControlsEnabled = true
	end)
	if self.conn then
		self.conn:Disconnect()
		self.conn = nil
	end
	self.ui.ctx.cam.show = nil
	self.ui.ctx.cam.cur = nil
	if self.folder then
		self.folder:Destroy()
		self.folder = nil
		self.model = nil
	end
end

function AvatarUI:select(id: string)
	if self.sel == id then
		return
	end
	self.sel, self.job = id, entry(id).Job or id
	self.evo = true
	self.ask.Visible = false
	self.giftWin.Visible = false
	self:refresh()
	self:_dress(true)
end

----------------------------------------------------------------- 文字と ボタン
function AvatarUI:refresh()
	if not self.root.Visible then
		return
	end
	local p = self:_prof()
	local own, on, jobs = p.OwnedEvo or {}, p.EvoOn or {}, p.OwnedJobs or {}
	local e: any = entry(self.sel)
	local skins = p.Skins or {}
	local jc: any = JobConfig.get(self.job)
	local have = tonumber(p.Diamonds) or 0
	self.dia.Text = tostring(have)
	for id, r in self.rows do
		local it: any = entry(id)
		local has = it.Job and skins[id] or own[id]
		local using = EvoConfig.using(p, it.Job or id)
		Style.mark(r.btn, id == self.sel, 34, 4)
		r.price.Text = has and ((it.Job and using == id or not it.Job and using == true) and "使用中" or "持っている") or it.Job and not it.Price and "シーズンパス限定" or Lang.f("ダイヤ %d", it.Price)
		r.price.TextColor3 = has and rgb(140, 255, 150) or it.Job and not it.Price and rgb(170, 224, 255) or YELLOW
	end
	self.name.Text = e.Name
	self.name.TextColor3 = e.Color
	local season = e.Job and not e.Price -- シーズンパスの もの（ダイヤでは 買えない）
	self.sub.Text = Lang.f(season and "%sの限定アバター" or e.Job and "%sのアバター" or "%sの進化アバター", jc.Name)
	self.desc.Text = e.Desc
	for k, b in self.tog do
		b.BackgroundColor3 = k == self.evo and rgb(255, 200, 40) or rgb(70, 55, 100)
	end
	self.fullBtn.Text = self.full and "変身を解く" or "変身"
	self.fullBtn.BackgroundColor3 = self.full and GREY or GREEN
	local b = self.buy
	Style.icon(b, nil)
	self.gift.Visible = not season
	b.Size = UDim2.new(1, season and -28 or -128, 0, 70)
	self.tog[true].Text = season and "限定" or e.Job and e.Short or "進化"
	if e.Job then
		if skins[e.Id] then
			local using = EvoConfig.using(p, e.Job) == e.Id
			b.Text = using and "ノーマルに戻す" or "使う"
			b.BackgroundColor3 = using and GREY or GREEN
			self.note.Text = "タイプのカードからも切り替えできます"
		elseif e.Price then
			b.Text = tostring(e.Price)
			Style.icon(b, Art.Dia.one)
			b.BackgroundColor3 = have >= e.Price and GREEN or rgb(110, 90, 150)
			self.note.Text = "買うとすぐに使えます"
		else
			b.Text = "シーズンパスを見る"
			b.BackgroundColor3 = GREEN
			self.note.Text = e.Id == "moong" and "シーズンパスのLv.30でもらえます" or "シーズンパスを買うとすぐに使えます"
		end
	elseif not own[e.Id] then
		b.Text = tostring(e.Price)
		Style.icon(b, Art.Dia.one)
		b.BackgroundColor3 = have >= e.Price and GREEN or rgb(110, 90, 150)
		self.note.Text = jobs[e.Id] and "買うとすぐに使えます" or Lang.f("%sを仲間にすると使えます（先に買ってもOK）", jc.Name)
	elseif not jobs[e.Id] then
		b.Text = "持っている"
		b.BackgroundColor3 = GREY
		self.note.Text = Lang.f("%sを仲間にすると使えます", jc.Name)
	else
		b.Text = on[e.Id] and "ノーマルに戻す" or "使う"
		b.BackgroundColor3 = on[e.Id] and GREY or GREEN
		self.note.Text = "タイプのカードからも切り替えできます"
	end
end

function AvatarUI:_action()
	local ui = self.ui
	local p = self:_prof()
	local e: any = entry(self.sel)
	ui.ctx.fx:play("click")
	if e.Job then
		if (p.Skins or {})[e.Id] then
			ui:_call("equipEvo", e.Id, EvoConfig.using(p, e.Job) ~= e.Id)
			self:refresh()
			return
		elseif not e.Price then
			self:close()
			ui.pass:open()
			return
		end
	end
	if (p.OwnedEvo or {})[e.Id] then
		if (p.OwnedJobs or {})[e.Id] then
			ui:_call("equipEvo", e.Id, not (p.EvoOn or {})[e.Id])
			self:refresh()
		end
	elseif (tonumber(p.Diamonds) or 0) < e.Price then
		self:close()
		ui.diamond:open()
		ui:error("NO_DIAMONDS")
	else
		self.giftTo = nil
		self.askYes.Text = "買う"
		self.askText.Text = Lang.f("「%s」をダイヤ%dで買いますか？", Lang.t(e.Name), e.Price)
		self.ask.Visible = true
	end
end

-- おなじ サーバーの フレンドを ならべる
function AvatarUI:_friends()
	local ui, id = self.ui, self.sel
	local e: any = entry(id)
	for _, c in self.giftRows:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	self.giftNote.Text = "探しています…"
	self.giftWin.Visible = true
	local tk = {}
	self.giftTk = tk
	local res = ui.ctx:giftList(id)
	if self.giftTk ~= tk or self.sel ~= id then
		return
	end
	local list = res and res.ok and res.list or {}
	self.giftNote.Text = #list == 0 and "同じサーバーにいるフレンドに贈れます。今は誰もいません" or ""
	self.giftBtns = {}
	for i, f in list do
		local b = button(self.giftRows, "", f.has and GREY or GREEN, { Size = UDim2.new(1, -4, 0, 50), LayoutOrder = i, AutoLocalize = false, ZIndex = 8 })
		b.Text = f.has and Lang.f("%s（持っている）", f.name) or f.name
		b.Activated:Connect(function()
			ui.ctx.fx:play("click")
			if f.has then
				self:_say("そのフレンドはもう持っているよ")
			elseif (tonumber(self:_prof().Diamonds) or 0) < e.Price then
				self:close()
				ui.diamond:open()
				ui:error("NO_DIAMONDS")
			else
				self.giftTo = f
				self.askYes.Text = "贈る"
				self.askText.Text = Lang.f("%sさんに「%s」をダイヤ%dで贈りますか？", f.name, Lang.t(e.Name), e.Price)
				self.ask.Visible = true
			end
		end)
		self.giftBtns[i] = b
	end
end

function AvatarUI:_give()
	if self.busy then
		return
	end
	self.busy = true
	local f = self.giftTo
	local res = self.ui:_call("giftEvo", self.sel, f.uid)
	self.busy = false
	self.giftTo = nil
	self.ask.Visible, self.giftWin.Visible = false, false
	if res and res.ok then
		self:_say(Lang.f("%sさんに贈ったよ！", f.name))
	elseif self.root.Visible then
		self:_say("できなかった")
	end
	self:refresh()
end

function AvatarUI:_buy()
	if self.busy then
		return
	end
	self.busy = true
	local id = self.job
	local res = self.ui:_call("buyEvo", id)
	self.busy = false
	self.ask.Visible = false
	if res and res.ok then
		self.evo = true
		self:_say("進化アバターをゲット！")
		self:_dress(false)
		self:_perform({ { "ult" } })
	elseif self.root.Visible then
		self:_say("できなかった")
	end
	self:refresh()
end

----------------------------------------------------------------- 舞台
function AvatarUI:_stage()
	if self.folder then
		return
	end
	local f = new("Folder", { Name = "HA_Showcase" }, workspace)
	self.folder = f
	local function block(size: Vector3, at: Vector3, col: Color3, props: { [string]: any }?): Part
		local p = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = size, CFrame = CFrame.new(O + at), Color = col, Material = Enum.Material.SmoothPlastic, TopSurface = Enum.SurfaceType.Smooth }, f)
		for k, v in props or {} do
			(p :: any)[k] = v
		end
		return p
	end
	block(Vector3.new(170, 2, 80), Vector3.new(0, -1, -10), rgb(34, 22, 54))
	-- うしろの かべ（研究所の 絵）
	local wall = block(Vector3.new(120, 68, 1), Vector3.new(0, 24, -34), rgb(16, 9, 28))
	local sg = new("SurfaceGui", { Face = Enum.NormalId.Back, LightInfluence = 0, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(1200, 680) }, wall)
	image(sg, Art.UI.selectBg, { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop, ImageColor3 = rgb(130, 120, 150) })
	-- 光る 台
	local turn = CFrame.new(O + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90))
	self.disc = block(Vector3.new(0.2, 11, 11), Vector3.zero, rgb(170, 90, 255), { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, CFrame = turn })
	block(Vector3.new(0.26, 10.2, 10.2), Vector3.zero, rgb(28, 18, 46), { Shape = Enum.PartType.Cylinder, CFrame = turn })
	local lamp = block(Vector3.new(1, 1, 1), Vector3.new(0, 12, 14), INK, { Transparency = 1 })
	new("PointLight", { Range = 34, Brightness = 0.45, Color = rgb(255, 246, 235) }, lamp)
	local cam = self.ui.ctx.cam
	cam.show = { at = O + Vector3.new(0, 4, 0), dist = NEAR, want = NEAR }
	self.pos, self.vel, self.acting = Vector3.zero, Vector3.zero, false
	self.conn = RunService.RenderStepped:Connect(function(dt)
		self:_step(math.min(dt, 0.05))
	end)
end

-- じぶんの コピーを つくる（本物と おなじ 関節・装備）
function AvatarUI:_copy(): Model?
	local char = player.Character
	if not char then
		return nil
	end
	local ok, m = pcall(function()
		local was = char.Archivable
		char.Archivable = true
		local c = char:Clone()
		char.Archivable = was
		return c
	end)
	if not ok or not m then
		return nil
	end
	for _, d in m:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Highlight") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Sound") or d:IsA("Light") or d:IsA("Trail") or d:IsA("Fire") or d:IsA("ForceField") or (d:IsA("Model") and d.Name == "HA_Gear") then
			d:Destroy()
		end
	end
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		m:Destroy()
		return nil
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.Anchored = d == root
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.PlatformStand = true -- じぶんで 立たせる
	end
	m.Name = "Showcase"
	m:SetAttribute("FighterId", nil)
	m.PrimaryPart = root
	return m
end

-- 今の タイプ・見た目を 着せる。demo … 技を ひととおり 見せる
function AvatarUI:_dress(demo: boolean?)
	self.token = {}
	self.acting = false
	self.pos, self.vel = Vector3.zero, Vector3.zero
	if not self.model or not self.model.Parent then
		self.model = self:_copy()
		if not self.model then
			return
		end
		self:_place()
		self.model.Parent = self.folder
	end
	Mutation.apply(self.model, self.job, self.full or nil, nil, self:_look())
	self:_soft()
	if self.disc then
		local e: any = entry(self.sel)
		local jc: any = JobConfig.get(self.job)
		self.disc.Color = (self.evo and e.Color or jc.Color):Lerp(Color3.new(0, 0, 0), 0.45) -- まぶしく ない くらい
	end
	self.ui.ctx.cam.show.want = NEAR
	if demo then
		local tk = self.token
		task.delay(1.6, function()
			if self.token == tk then
				self:_perform({ self.moves[1][2], self.moves[4][2] })
			end
		end)
	end
end

-- 変身した すがた ⇔ ふだんの 装備（奥義を うたずに 見くらべる）
function AvatarUI:_change()
	if not self.model or not self.root.Visible then
		return
	end
	local fx = self.ui.ctx.fx
	self.full = not self.full
	if self.full then
		fx:play("cheer", 1.3, 0.35)
	else
		fx:play("click")
		fx:shed(self.model, self.job) -- よろいが パリーンと はがれる
	end
	self:refresh()
	self:_dress()
end

-- あとから つく 装備も 当たらない ように
function AvatarUI:_soft()
	for _, d in self.model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		elseif d:IsA("PointLight") then
			d.Brightness = math.min(d.Brightness, 0.5) -- 近くで 見るので よろいの あかりも ひかえめ
		end
	end
end

function AvatarUI:_place()
	local m = self.model
	local root = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	local h = (hum and hum.HipHeight or 2) + root.Size.Y / 2
	-- 見せる ときは こちらを むいて ゆっくり ゆれる。技の ときは よこ（ゲームと おなじ）
	local yaw = self.acting and -90 or 180 + math.sin(os.clock() * 0.8) * 42
	local cf = CFrame.new(O + self.pos + Vector3.new(0, h, 0)) * CFrame.Angles(0, math.rad(yaw), 0)
	root.CFrame = self.acting and cf or cf:Lerp(CFrame.new(cf.Position) * root.CFrame.Rotation, 0.8)
end

function AvatarUI:_step(dt: number)
	if self.acting then
		local p = self.pos + self.vel * dt
		local gnd = p.Y <= 0
		self.pos = Vector3.new(math.clamp(p.X, -14, 14), math.max(0, p.Y), 0)
		self.vel = Vector3.new(self.vel.X * math.exp(-(gnd and 7 or 1.6) * dt), gnd and math.max(0, self.vel.Y) or self.vel.Y - 150 * dt, 0)
	else
		self.pos = self.pos:Lerp(Vector3.zero, 1 - math.exp(-6 * dt))
	end
	self:_place()
end

----------------------------------------------------------------- 技を 見せる
function AvatarUI:_perform(groups: { { string } })
	local m = self.model
	if self.acting or not m or not self.root.Visible then
		return
	end
	local tk = {}
	self.token = tk
	local fx, cam = self.ui.ctx.fx, self.ui.ctx.cam
	local job, evo = self.job, self:_look()
	local function live(): boolean
		return self.token == tk and self.root.Visible and m.Parent ~= nil
	end
	self.acting = true
	self.pos, self.vel = Vector3.new(-3, 0, 0), Vector3.zero
	task.spawn(function()
		for gi, keys in groups do
			local ult = keys[1] == "ult"
			if ult then
				-- 全身の 変身 → 時間停止 → 大わざ
				Mutation.apply(m, job, true, nil, evo)
				self:_soft()
				fx:ultFreeze(m, job, JobConfig.Ult.Freeze)
				task.wait(JobConfig.Ult.Freeze)
				if not live() then
					return
				end
				cam.show.want = FAR
			end
			for _, key in keys do
				local mv: any = JobConfig.move(job, key)
				local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
				if mv and root then
					Pose.play(m, mv.Fx or "punch", mv.Startup, mv.Active, mv.Recovery)
					fx:swing(root.Position, job, key, 1, m)
					if mv.Lunge then
						self.vel = Vector3.new(mv.Lunge, 0, 0)
					end
					if mv.Proj then
						task.delay(mv.Startup, function()
							if live() then
								self.shots = (self.shots or 0) - 1
								local id = "show" .. self.shots
								local life = math.min(mv.Proj.Life, 0.5)
								fx:proj({ kind = "spawn", id = id, pos = root.Position + Vector3.new(2.5, 0.8, 0), vel = Vector3.new(mv.Proj.Speed, 0, 0), life = life, r = mv.Proj.Radius, job = job, fx = mv.Fx, evo = evo or nil })
								task.wait(life)
								fx:proj({ kind = "end", id = id })
							end
						end)
					end
					task.wait(JobConfig.total(mv) + 0.05)
					if not live() then
						return
					end
				end
			end
			if ult then
				task.wait(1.4)
				if not live() then
					return
				end
				cam.show.want = NEAR
				self.acting = false -- 変身した すがたを 正面から
				task.wait(self.full and 0.2 or 3)
				if not live() or self.full then
					return -- 変身モードの ときは とけない
				end
				fx:shed(m, job)
				task.wait(JobConfig.Ult.Shed)
				if not live() then
					return
				end
				Mutation.apply(m, job, nil, nil, evo)
				self:_soft()
			elseif gi < #groups then
				task.wait(0.5)
				if not live() then
					return
				end
				self.pos = Vector3.new(-3, 0, 0)
			end
		end
		self.acting = false
	end)
end

return AvatarUI

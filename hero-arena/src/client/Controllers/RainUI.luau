--!strict
-- ロビーの イベントの カウント（コイン・ダイヤの 雨、巨大化、つぎの 雨まで）。画面の 上の まん中
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local DropConfig = require(Shared:WaitForChild("Config"):WaitForChild("DropConfig"))
local Style = require(script.Parent:WaitForChild("Style"))

local rgb, new, corner, stroke, label, image = Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local RainUI = {}
RainUI.__index = RainUI
RainUI.now = function(): number
	return workspace:GetServerTimeNow()
end

local EV = {
	{ id = "coin", text = "コインの雨", pic = Art.Icon.coin, color = rgb(255, 205, 70) },
	{ id = "dia", text = "ダイヤの雨", pic = Art.Dia.one, color = rgb(130, 220, 255) },
	{ id = "giant", text = "みんな巨大化", pic = Art.UI.ic.dna, color = rgb(120, 230, 130) },
}

function RainUI.new(ui: any)
	local self: any = setmetatable({ ui = ui, rows = {}, long = {} }, RainUI)
	local f = new("Frame", { Name = "RainCount", Size = UDim2.fromOffset(400, 104), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), BackgroundTransparency = 1, Visible = false, ZIndex = 30 }, ui.gui)
	new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, f)
	self.scale = new("UIScale", {}, f)
	self.frame = f
	for i = 1, 3 do
		local r = new("Frame", { Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = rgb(24, 14, 44), BackgroundTransparency = 0.12, LayoutOrder = i, Visible = false, ZIndex = 30 }, f)
		corner(r, 14)
		local line = stroke(r, 3, rgb(255, 205, 70))
		self.rows[i] = {
			frame = r,
			line = line,
			pic = image(r, "", { Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(8, 4), ScaleType = Enum.ScaleType.Fit, ZIndex = 31 }),
			name = label(r, { Size = UDim2.fromOffset(150, 22), Position = UDim2.fromOffset(56, 4), Text = "", TextXAlignment = LEFT, ZIndex = 31 }),
			got = label(r, { Size = UDim2.fromOffset(200, 15), Position = UDim2.fromOffset(56, 26), Text = "", TextColor3 = rgb(210, 200, 230), Font = Style.JP2, TextXAlignment = LEFT, ZIndex = 31 }),
			time = label(r, { Size = UDim2.fromOffset(110, 34), Position = UDim2.new(1, -122, 0, 5), Text = "", AutoLocalize = false, TextXAlignment = RIGHT, ZIndex = 31 }),
			bar = new("Frame", { Size = UDim2.new(1, -20, 0, 3), Position = UDim2.new(0, 10, 1, -6), BorderSizePixel = 0, ZIndex = 31 }, r),
		}
	end
	return self
end

-- いま 出す もの。1秒に 数回 よぶ
function RainUI:step()
	local now, on = RainUI.now(), {}
	local drop = self.ui.ctx.state.profile and self.ui.ctx.state.profile.Drop
	local function got(kind: string): string
		local cap = DropConfig.Kinds[kind].Cap
		local n = DropConfig.today(drop, kind, now)
		return n >= cap and Lang.f("本日の上限に達しました（%d個）", cap) or Lang.f("今日 %d / %d個", n, cap)
	end
	for _, e in EV do
		local z = workspace:GetAttribute("HA_Ev_" .. e.id)
		local left = typeof(z) == "number" and z - now or 0
		if left > 0 then
			self.long[e.id] = math.max(self.long[e.id] or 0, left)
			local by = workspace:GetAttribute("HA_Ev_" .. e.id .. "By")
			table.insert(on, { e = e, left = left, by = typeof(by) == "string" and by or nil, k = left / self.long[e.id], got = e.id ~= "giant" and got(e.id) or "" })
		else
			self.long[e.id] = nil
		end
	end
	local _, _, nk, at = DropConfig.weekly(now)
	if nk and at and #on == 0 then
		local e = nk == "dia" and EV[2] or EV[1]
		table.insert(on, { e = e, left = at - now, k = math.clamp((at - now) / DropConfig.Every, 0, 1), next = true, got = got(nk) })
	end
	local show = #on > 0 and self.ui.mode == "lobby"
	self.frame.Visible = show
	if show then
		self.scale.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.X / 1100, 0.7, 1)
	end
	for i, r in self.rows do
		local o = show and on[i]
		r.frame.Visible = o ~= nil and o ~= false
		if o then
			local s = math.ceil(o.left)
			r.pic.Image = o.e.pic
			r.name.Text = if o.next then (o.e.id == "dia" and "次はダイヤの雨" or "次はコインの雨") elseif o.by then Lang.f("%sさんの雨", o.by) else o.e.text
			r.got.Text = o.got
			r.time.Text = ("%d:%02d"):format(s // 60, s % 60)
			r.time.TextColor3 = not o.next and s <= 5 and rgb(255, 90, 90) or Color3.new(1, 1, 1)
			r.line.Color, r.bar.BackgroundColor3 = o.e.color, o.e.color
			r.bar.Size = UDim2.new(o.k, -20 * o.k, 0, 3)
		end
	end
	self.count = #on
end

return RainUI

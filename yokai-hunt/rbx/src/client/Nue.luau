--!strict
-- 鵺の黒い煙：頭と背からは、いつも細く立つ。名を呼ばれて人が離れると、その人の所（澪＝左の腕・源次＝虎の脚・おたま＝蛇の尾）がほどけて、煙になる
-- 三人とも離れると、体ごと、泣き声だけの黒い霧になる
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, Assets = require(Shared.Config), require(Shared.Assets)
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local M = C.M
local Nue = {}
local OF = { mio = { "ForearmL", "HandL" }, genji = { "ShinL", "ShinR" }, otama = { "Tail3", "Tail6" } } :: { [string]: { string } }
local BOLT = Color3.fromRGB(214, 230, 255)
local function smoke(m: any, bone: string, rate: number, k: number): any
	local o = Fx.spot(Vector3.zero)
	o.Size = Vector3.one * 0.32 * k * M
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Rate, e.Lifetime, e.Speed = "rbxassetid://" .. tostring((Assets.img :: any).p_smoke or 0), rate, NumberRange.new(0.9, 1.9), NumberRange.new(1, 3.4)
	e.FlipbookLayout, e.FlipbookMode = Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot
	e.Color, e.LightInfluence, e.LightEmission = ColorSequence.new(Color3.fromRGB(26, 27, 32)), 0.6, 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5 * k), NumberSequenceKeypoint.new(1, 3.1 * k) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.18, 0.42), NumberSequenceKeypoint.new(1, 1) })
	e.Acceleration, e.Drag, e.SpreadAngle, e.Rotation = Vector3.new(0, 4.5, 0), 1.2, Vector2.new(50, 50), NumberRange.new(0, 360)
	e.Parent = o
	return { o = o, e = e, bone = bone }
end
function Nue.new(m: any): any
	return { puffs = { smoke(m, "Head", 7, 1), smoke(m, "Chest", 5, 1.3) }, gone = {} :: { [string]: boolean }, n = 0 }
end
-- 拳が落ちる時、天井の穴から、稲妻が二筋
function Nue.bolt(p: Vector3)
	local a = p + Vector3.new(0, 6.2 * M, 0)
	for k = 1, 2 do
		local q = a + Vector3.new((k * 2 - 3) * 1.2, 0, 0)
		for i = 1, 5 do
			local b = i == 5 and p or a:Lerp(p, i / 5) + Vector3.new(math.random() * 5 - 2.5, 0, math.random() * 5 - 2.5)
			Fx.streak(q, b, 1.5 / k, BOLT, 0.34)
			q = b
		end
	end
	Fx.sound("break", p, 0.7, 0.6); Fx.sound("ji_wareru", p, 0.8, 1.2)
end
function Nue.step(s: any, m: any)
	local now = string.split(m.o:GetAttribute("Gone") or "", ",")
	for _, k in now do
		if OF[k] and not s.gone[k] then
			s.gone[k] = true; s.n += 1
			for _, b in OF[k] do table.insert(s.puffs, smoke(m, b, 13, 1)) end
		end
	end
	if s.n >= 3 and not s.veil and m.alive then -- 残ったのは、泣き声だけ
		local h = Instance.new("Highlight")
		h.FillColor, h.FillTransparency, h.OutlineTransparency, h.DepthMode = Color3.fromRGB(12, 13, 18), 0.22, 1, Enum.HighlightDepthMode.Occluded
		h.Adornee, h.Parent = m.p.model, m.p.model
		s.veil = h
		table.insert(s.puffs, smoke(m, "Hips", 12, 1.7)); table.insert(s.puffs, smoke(m, "Spine", 12, 1.7))
		Fx.wail(0.6)
	end
	if s.veil and not m.alive then s.veil:Destroy(); s.veil = nil; s.n = 0 end -- 還る時は、青い火に任せる
	for _, q in s.puffs do
		q.e.Enabled = m.alive
		q.o.Position = m.p:at(q.bone).Position
	end
end
function Nue.drop(s: any)
	for _, q in s.puffs do q.o:Destroy() end
	if s.veil then s.veil:Destroy() end
end
return Nue

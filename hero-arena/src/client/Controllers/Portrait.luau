--!strict
-- 対戦カードの 顔：その人の 今の アバター（タイプの そうび つき・変身中は 変身の すがた）を まるの 中に うつす
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Mutation = require(Shared:WaitForChild("Mutation"))
local Style = require(script.Parent:WaitForChild("Style"))
local new, rgb = Style.new, Style.rgb

local Portrait = {}
Portrait.__index = Portrait

local FOV = 24
local WAIT = 0.35 -- すがたが かわった あと、そうびが そろうまで

function Portrait.modelOf(id: number): Model?
	if id > 0 then
		local p = Players:GetPlayerByUserId(id)
		return p and p.Character
	end
	local bots = workspace:FindFirstChild("Bots")
	for _, c in bots and bots:GetChildren() or {} do
		if c:GetAttribute("FighterId") == id then
			return c :: Model
		end
	end
	return nil
end

-- 今の すがたを コピー（うごかない 見本）
function Portrait.copy(char: Model): Model?
	local mu = char:FindFirstChild("Mutation")
	local job = mu and mu:GetAttribute("Job")
	if not mu or not job then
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
		if d:IsA("LuaSourceContainer") or d:IsA("Highlight") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Sound") or d:IsA("Trail") or d:IsA("Fire") or d:IsA("ForceField") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	m:SetAttribute("FighterId", nil)
	pcall(Mutation.apply, m, job :: string, mu:GetAttribute("Full") == true, mu:GetAttribute("Boss") :: any, mu:GetAttribute("Skin") or mu:GetAttribute("Evo") == true)
	if mu:GetAttribute("Awake") then
		pcall(Mutation.awaken, m, true)
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	return m
end

-- 顔と 肩が 入る カメラ（すこし ななめ）
function Portrait.view(m: Model): CFrame?
	local head = m:FindFirstChild("Head") :: BasePart?
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not head or not root then
		return nil
	end
	local h = math.max(head.Size.Y, 0.8)
	local at = head.Position + Vector3.new(0, h * 0.12, 0)
	local dir = (root.CFrame.Rotation * CFrame.Angles(0, math.rad(-22), 0)):VectorToWorldSpace(Vector3.new(0, 0.06, -1)).Unit
	return CFrame.lookAt(at + dir * (h * 1.15 / math.tan(math.rad(FOV / 2))), at)
end

function Portrait.new(parent: Instance, props: { [string]: any }): any
	local z = props.ZIndex or 2
	-- まるく 切りぬく
	local g = new("CanvasGroup", { BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false }, parent)
	for k, v in props do
		(g :: any)[k] = v
	end
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, g)
	local vp = new("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = rgb(185, 185, 205), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-0.3, -1, -0.7), ZIndex = z }, g)
	local cam = new("Camera", { FieldOfView = FOV }, vp)
	vp.CurrentCamera = cam
	local world = new("WorldModel", {}, vp)
	return setmetatable({ root = g, vp = vp, cam = cam, world = world, model = nil, seen = nil, since = 0, done = nil }, Portrait)
end

-- すがたが かわって いたら とりなおす。うつせて いれば true
function Portrait:update(id: number): boolean
	local char = Portrait.modelOf(id)
	local mu = char and char:FindFirstChild("Mutation")
	-- そうびの さいごの しるし（Full）が つくまで まつ
	if not char or not mu or mu:GetAttribute("Full") == nil or not char:FindFirstChild("Head") then
		return self.model ~= nil
	end
	local awake = mu:GetAttribute("Awake") == true
	local now = os.clock()
	if self.seen ~= mu or self.awake ~= awake then
		self.seen, self.awake, self.since, self.done = mu, awake, now, false
	end
	if self.done or now - self.since < WAIT then
		return self.model ~= nil
	end
	self.done = true
	local m = Portrait.copy(char)
	local cf = m and Portrait.view(m)
	if not m or not cf then
		if m then
			m:Destroy()
		end
		return self.model ~= nil
	end
	if self.model then
		self.model:Destroy()
	end
	m.Parent = self.world
	self.model = m
	self.cam.CFrame = cf
	self.root.Visible = true
	return true
end

return Portrait

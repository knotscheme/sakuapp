--!strict
-- うでを ふる（手作りの かんたんアニメ）。肩の Motor6D の C0 を 一時的に まわす。
-- 見た目だけ（その人の 画面で うごかす）。だれのキャラでも 使える。
local RunService = game:GetService("RunService")

local Pose = {}

-- わざの 見た目 → { 右うで(はじめ, おわり), 左うで(はじめ, おわり) }（度。前に あげるのが +）
local CURVES: { [string]: { number } } = {
	slash = { 150, -30, 20, 20 },
	slashUp = { -10, 175, 10, 10 },
	punch = { 10, 95, -20, -30 },
	punchUp = { -10, 175, 0, 0 },
	repel = { 20, 95, 20, 95 },
	magic = { 40, 95, 0, 0 },
	burst = { 30, 100, 30, 100 },
	pillar = { 60, 175, 60, 175 },
	fireball = { 30, 95, 0, 0 },
	pull = { 100, 60, 100, 60 },
	dash = { 60, 80, 60, 80 },
	ultBeast = { 170, -40, 170, -40 },
	ultFlame = { 175, 100, 175, 100 },
	ultMagnet = { 90, 100, 90, 100 },
}

local running: { [Model]: { conn: RBXScriptConnection, restore: () -> () } } = {}

local function motors(char: Model): (Motor6D?, Motor6D?, boolean)
	local ru = char:FindFirstChild("RightUpperArm")
	if ru then
		local lu = char:FindFirstChild("LeftUpperArm")
		local r = ru:FindFirstChild("RightShoulder") :: Motor6D?
		local l = lu and lu:FindFirstChild("LeftShoulder") :: Motor6D? or nil
		return r, l, true
	end
	local t = char:FindFirstChild("Torso")
	if t then
		return t:FindFirstChild("Right Shoulder") :: Motor6D?, t:FindFirstChild("Left Shoulder") :: Motor6D?, false
	end
	return nil, nil, false
end

local function rot(r15: boolean, deg: number, left: boolean): CFrame
	local a = math.rad(deg)
	if r15 then
		return CFrame.Angles(a, 0, 0)
	end
	return CFrame.Angles(0, 0, left and -a or a)
end

-- startup … ふりかぶる時間、active … ふりきる時間、hold … のこす時間
function Pose.play(char: Model?, fx: string, startup: number, active: number, hold: number)
	if not char then
		return
	end
	local c = CURVES[fx] or CURVES.punch
	local r, l, r15 = motors(char)
	if not r then
		return
	end
	local prev = running[char]
	if prev then
		prev.conn:Disconnect()
		prev.restore()
	end
	local r0 = r.C0
	local l0 = l and l.C0 or nil
	local function restore()
		pcall(function()
			if r.Parent then
				r.C0 = r0
			end
			if l and l0 and l.Parent then
				l.C0 = l0
			end
		end)
	end
	local t0 = os.clock()
	local total = startup + active + hold
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local ra, la
		if t < startup then
			local k = t / math.max(0.01, startup)
			ra = c[1] * k
			la = c[3] * k
		elseif t < startup + active then
			local k = (t - startup) / math.max(0.01, active)
			k = 1 - (1 - k) ^ 3
			ra = c[1] + (c[2] - c[1]) * k
			la = c[3] + (c[4] - c[3]) * k
		elseif t < total then
			local k = (t - startup - active) / math.max(0.01, hold)
			ra = c[2] * (1 - k)
			la = c[4] * (1 - k)
		else
			conn:Disconnect()
			running[char] = nil
			restore()
			return
		end
		local ok = pcall(function()
			if r.Parent then
				r.C0 = r0 * rot(r15, ra, false)
			end
			if l and l0 and l.Parent then
				l.C0 = l0 * rot(r15, la, true)
			end
		end)
		if not ok then
			-- かきこめない モーター（とくしゅな リグ）なら すぐ やめる
			conn:Disconnect()
			running[char] = nil
		end
	end)
	running[char] = { conn = conn, restore = restore }
end

return Pose

--!strict
-- 霧の校舎の外側。妻の壁（Ura22）の部品を写して、横の壁と奥を囲み、瓦の屋根を架ける。まわりには、地面と木を続ける
-- 新しい模型や絵は使わない（どれも stage22 にある物）。形の下見は tools/kakoi_look.py
local C = require(script.Parent.Config)
local M = C.M
local K = {}
local X0, X1, Y0, Y1 = -4.62, 9.46, 391.2, 424.14 -- 校舎の外の面
local EAVE, UP, SIDE = 7.15, 4.7, 0.8 -- 軒の高さ、棟までの高さ、軒の出
local MID, HALF = (X0 + X1) / 2, (X1 - X0) / 2 + SIDE
local PIC: { [string]: string } = { plank = "rbxassetid://133707308018293", oka = "rbxassetid://79843282405585" } -- skins と同じ、審査済みの絵
local function at(x: number, y: number, z: number): Vector3 return Vector3.new(-x, z, y) * M end
-- 横と裏の茂み。{ 部品, x, y, 向き, 大きさ }
K.wood = {
	{ "Sugi21", -11, 419, 40, 1.25 }, { "Momiji21", -9.4, 412.5, 120, 1.2 }, { "Sugi21", -13.5, 408, 200, 1.4 }, { "Sugi21", -10.6, 401, 310, 1.15 }, { "Sugi21", -15, 396, 80, 1.35 }, { "Momiji21", -17, 415, 260, 1.3 },
	{ "Sugi21", 15.5, 420, 150, 1.3 }, { "Momiji21", 14.2, 413, 20, 1.15 }, { "Sugi21", 18, 407, 250, 1.4 }, { "Sugi21", 15, 399, 330, 1.2 }, { "Sugi21", 21, 414, 60, 1.35 },
	{ "Sugi21", -20, 405, 15, 1.5 }, { "Sugi21", -23, 420, 170, 1.45 }, { "Sugi21", -19, 388, 230, 1.5 }, { "Sugi21", -26, 394, 95, 1.6 }, { "Sugi21", -11, 386, 285, 1.35 }, { "Sugi21", 25, 402, 45, 1.5 }, { "Sugi21", 23, 390, 140, 1.5 }, { "Sugi21", 27, 418, 320, 1.55 },
	{ "Sugi21", -4, 384, 100, 1.4 }, { "Sugi21", 5, 382, 10, 1.3 }, { "Sugi21", 13, 386, 190, 1.4 },
	{ "Susuki21", -6.2, 421, 0, 0.9 }, { "Susuki21", -5.9, 416, 70, 0.8 }, { "Susuki21", -6.4, 409, 150, 1 }, { "Susuki21", 11, 421.5, 210, 0.9 }, { "Susuki21", 10.8, 415, 300, 0.85 }, { "Susuki21", 11.4, 408, 30, 1 },
	{ "Ochiba21", -7.5, 422.4, 0, 1 }, { "Ochiba21", -7, 413, 90, 1 }, { "Ochiba21", 12.2, 422.4, 180, 1 }, { "Ochiba21", 12, 412, 40, 1 },
} :: { any }

function K.build(f: Instance, kit: (string) -> any, mesh: any)
	-- 部品を一つ写して置く。o: 置き方の芯、dx,dy,dz: 芯からのずれ（m。左右, 奥, 上）、大きさ（m）
	local function copy(n: string, o: CFrame, dx: number, dy: number, dz: number, sx: number, sy: number, sz: number): any
		local s = kit(n)
		if not s then return nil end
		local p = s:Clone()
		p.Name, p.Size, p.CFrame = "Kakoi", Vector3.new(sx, sz, sy) * M, o * CFrame.new(at(dx, dy, dz))
		p.CanCollide, p.CanQuery, p.CanTouch, p.Anchored = false, false, false, true
		p.Parent = f
		return p
	end
	-- 四角い材。img: 絵の名（無ければ、ただの色）
	local function bar(cf: CFrame, sx: number, sy: number, sz: number, c: Color3, img: string?, tile: number?, faces: { Enum.NormalId }?, class: string?): any
		local p = Instance.new((class or "Part") :: any) :: any
		p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = "Kakoi", true, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.CFrame, p.Color, p.Material = Vector3.new(sx, sz, sy) * M, cf, c, Enum.Material.Wood
		if img then
			for _, n in faces or {} do
				local t = Instance.new("Texture")
				t.Texture, t.Face, t.StudsPerTileU, t.StudsPerTileV = PIC[img], n, (tile or 1.6) * M, (tile or 1.6) * M
				t.Parent = p
			end
		end
		p.Parent = f
		return p
	end
	local WOOD = Color3.fromRGB(52, 38, 29)
	local PARTS = { "Ura22Plank", "Ura22Yoru21", "Ura22Akari21", "Ura22Ki21" }
	local base = mesh.Ura22Plank
	-- 妻の壁を、向きと幅を変えて写す。lit: 一階の窓に灯りをつけるか
	local function wall(o: CFrame, w: number, lit: boolean, names: { string })
		local k = w / base[5]
		for _, n in names do
			local b = mesh[n]
			local p = copy(n, o, (b[2] - base[2]) * k, b[3] - base[3], b[4], b[5] * k, b[6], b[7])
			if p and n == "Ura22Akari21" and not lit then -- 灯りの無い窓：夜の窓の絵に替える
				local a, s = p:FindFirstChildOfClass("SurfaceAppearance"), kit("Ura22Yoru21")
				local y = s and s:FindFirstChildOfClass("SurfaceAppearance")
				if a and y then a:Destroy(); y:Clone().Parent = p end
			end
		end
		bar(o * CFrame.new(at(-base[2] * k, 0, 1.17)), 2.3 * k, 0.05, 2.34, WOOD, "plank", 2, { Enum.NormalId.Front, Enum.NormalId.Back }) -- 裏口の所は、板でふさぐ
	end
	local L = (Y1 - Y0) / 2
	for i = 0, 1 do
		local y = Y1 - L * (i + 0.5)
		wall(CFrame.new(at(X0, y, 0)) * CFrame.Angles(0, math.pi / 2, 0), L, false, PARTS)
		wall(CFrame.new(at(X1, y, 0)) * CFrame.Angles(0, -math.pi / 2, 0), L, i == 1, PARTS) -- 宿直室のある側だけ、灯りがつく
	end
	wall(CFrame.new(at(MID, Y0, 0)) * CFrame.Angles(0, math.pi, 0), X1 - X0, false, { "Ura22Plank" })
	-- 屋根：瓦の面を、左右に二段ずつ。裏には板を張る
	local far, near = Y0 - 0.7, Y1 + 0.55
	local len = (near - far) / 2
	local tilt = math.atan2(UP, HALF)
	for _, s in { 1, -1 } do
		for r = 0, 1 do
			for i = 0, 1 do
				-- 写す元は、手前（奥の値が大きい方）へ下る面
				local o = CFrame.new(at(MID + s * HALF * (0.75 - r * 0.5), near - len * (i + 0.5), EAVE + UP * (0.25 + r * 0.5))) * CFrame.Angles(0, -s * math.pi / 2, 0)
				copy("Ura22Kawara", o, 0, 0, 0, len, HALF / 2, UP / 2)
			end
		end
		local slope = math.sqrt(UP * UP + HALF * HALF)
		local m = CFrame.new(at(MID + s * HALF / 2, (near + far) / 2, EAVE + UP / 2 - 0.07)) * CFrame.Angles(0, 0, s * tilt)
		bar(m, slope, near - far - 0.04, 0.08, Color3.fromRGB(36, 30, 27))
		for _, y in { near, far } do bar(CFrame.new(at(MID + s * HALF / 2, y, EAVE + UP / 2 - 0.1)) * CFrame.Angles(0, 0, s * tilt), slope, 0.07, 0.26, WOOD) end -- 破風の板
		-- 妻の三角：板を張る
		for _, y in { Y1 - 0.05, Y0 + 0.05 } do
			local w, h = (X1 - X0) / 2, UP * ((X1 - X0) / 2) / HALF
			bar(CFrame.new(at(MID + s * w / 2, y, EAVE + UP - h / 2 - 0.12)) * CFrame.Angles(0, s * math.pi / 2, 0), 0.08, w, h, WOOD, "plank", 2, { Enum.NormalId.Left, Enum.NormalId.Right }, "WedgePart")
			bar(CFrame.new(at(MID + s * w / 2, y, EAVE + (UP - h) / 2 - 0.1)), w, 0.08, UP - h + 0.2, WOOD, "plank", 2, { Enum.NormalId.Front, Enum.NormalId.Back })
		end
	end
	bar(CFrame.new(at(MID, (near + far) / 2, EAVE + UP + 0.06)), 0.42, near - far + 0.1, 0.30, Color3.fromRGB(50, 52, 56)) -- 棟
	-- 校舎のまわりの地面。霧に消える所まで続ける
	local g = bar(CFrame.new(at(2, 352, -0.56)), 260, 145, 1, Color3.fromRGB(46, 48, 40), "oka", 5, { Enum.NormalId.Top })
	g.Material, g.CastShadow = Enum.Material.Ground, false
end
return K

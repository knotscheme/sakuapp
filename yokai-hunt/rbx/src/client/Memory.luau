--!strict
-- 布の下に見える、昔の姿。画面を暗く沈め、墨の滲みの中に、その人が浮かぶ
local RS, Tween = game:GetService("ReplicatedStorage"), game:GetService("TweenService")
local Assets = require(RS:WaitForChild("Shared").Assets)
local Hud = require(script.Parent:WaitForChild("Hud")) :: any
local make, pic = Hud.make, Hud.pic
local gui = make("ScreenGui", { Name = "Memory", ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = -2, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Hud.gui.Parent)
local back = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(7, 8, 9), BackgroundTransparency = 1, BorderSizePixel = 0 }, gui)
local Memory = {}
local run = 0
local function ease(o: Instance, sec: number, to: { [string]: any }) Tween:Create(o, TweenInfo.new(sec, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), to):Play() end
-- list: { { 人の絵の名, 出てからの秒, いる秒, 横の位置 0〜1 } }
function Memory.show(list: { any }, sec: number)
	run += 1
	local id = run
	gui.Enabled = true
	Hud.quiet(true)
	ease(back, 1.2, { BackgroundTransparency = 0.12 })
	for _, q in list do
		task.delay(q[2], function()
			if run ~= id then return end
			local img = (Assets.img :: any)["mem_" .. q[1]]
			local ink = pic("disc", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(q[4], 0.44), Size = UDim2.fromScale(0.9, 0.9), SizeConstraint = Enum.SizeConstraint.RelativeYY, ImageColor3 = Color3.fromRGB(92, 98, 98), ImageTransparency = 1, ZIndex = 2 }, gui)
			local o = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(q[4], 0.5), Size = UDim2.fromScale(0.82, 0.82), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, Image = "rbxassetid://" .. (img or 0), ImageColor3 = Color3.fromRGB(196, 200, 196), ImageTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 3 }, gui)
			ease(ink, 1.4, { ImageTransparency = 0.72 })
			ease(o, 1.6, { ImageTransparency = 0.05 })
			ease(o, q[3] + 1.5, { Size = UDim2.fromScale(0.88, 0.88) }) -- ゆっくり近づく
			task.wait(q[3])
			ease(ink, 0.9, { ImageTransparency = 1 })
			ease(o, 0.9, { ImageTransparency = 1 })
			task.wait(1)
			ink:Destroy(); o:Destroy()
		end)
	end
	task.delay(sec, function()
		if run ~= id then return end
		ease(back, 1.2, { BackgroundTransparency = 1 })
		task.wait(0.9)
		if run == id then Hud.quiet(false) end
		task.wait(0.4)
		if run == id then gui.Enabled = false end
	end)
end
return Memory

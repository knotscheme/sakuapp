-- 調査用（オーナーだけ）：ボスの絵が帯のように残る不具合。画面の中にある「ボスの絵」の数と、置かれている場所を出す
local Players = game:GetService("Players")
local Sprite = require(script.Parent.Sprite)
local D = {}

function D.start(isBattle: () -> boolean)
	local plr = Players.LocalPlayer
	local owner = false
	pcall(function()
		if game.CreatorType == Enum.CreatorType.User then
			owner = plr.UserId == game.CreatorId
		else
			owner = plr:GetRankInGroup(game.CreatorId) >= 255
		end
	end)
	if not owner then
		return
	end
	_G.MTRdbg = { n = 0, last = "" }
	local pg = plr:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "DebugTrail"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 500
	gui.Parent = pg
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 0.3
	t.BackgroundColor3 = Color3.new(0, 0, 0)
	t.TextColor3 = Color3.new(1, 1, 0)
	t.TextSize = 12
	t.Font = Enum.Font.Code
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextYAlignment = Enum.TextYAlignment.Top
	t.Size = UDim2.fromOffset(420, 70)
	t.TextWrapped = true
	t.Position = UDim2.new(0, 8, 0, 140)
	t.Parent = gui
	task.spawn(function()
		while gui.Parent do
			task.wait(1)
			if not isBattle() then
				t.Visible = false
				continue
			end
			t.Visible = true
			local rc = Sprite.rectOf("Mon/pr_mist")
			local n, where, imgs = 0, {}, 0
			for _, d in pg:GetDescendants() do
				if d:IsA("ImageLabel") then
					imgs += 1
					if rc and string.find(d.Image, tostring(rc.id), 1, true) and math.abs(d.ImageRectSize.Y) == rc.h and (d.ImageRectOffset.X == rc.x or d.ImageRectOffset.X == rc.x + rc.w) then
						n += 1
						local p = d.Parent and d.Parent:GetFullName() or "?"
						where[p] = (where[p] or 0) + 1
					end
				end
			end
			local lines = { "[debug] boss images: " .. n .. " / all: " .. imgs .. " / removed: " .. _G.MTRdbg.n, _G.MTRdbg.last }
			for p, c in where do
				table.insert(lines, c .. "  " .. string.sub(p, -70))
				if #lines > 4 then
					break
				end
			end
			t.Text = table.concat(lines, "\n")
		end
	end)
end

return D

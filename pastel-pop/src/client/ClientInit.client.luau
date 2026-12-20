--!strict
-- クライアントの入口：コントローラーを組み立て、サーバーからの通知を各画面へ流す。
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local WeaponConfig = require(Shared:WaitForChild("Config"):WaitForChild("WeaponConfig"))
local RemoteRegistry = require(Shared:WaitForChild("Remotes"):WaitForChild("RemoteRegistry"))

local Controllers = script.Parent:WaitForChild("Controllers")
local FXController = require(Controllers:WaitForChild("FXController"))
local FPSController = require(Controllers:WaitForChild("FPSController"))
local UIController = require(Controllers:WaitForChild("UIController"))

local player = Players.LocalPlayer
local net = RemoteRegistry.client()

local ctx: any = {
	net = net,
	state = { profile = nil, rooms = {}, myRoom = nil, scoreboard = {}, match = nil },
}
ctx.fx = FXController.new()
ctx.fps = FPSController.new(ctx)
ctx.ui = UIController.new(ctx)
local ui, fps, fx, state = ctx.ui, ctx.fps, ctx.fx, ctx.state

local function applyProfile(p: any)
	if typeof(p) ~= "table" then
		return
	end
	state.profile = state.profile or {}
	for k, v in p do
		if k ~= "reason" and k ~= "ok" then
			state.profile[k] = v
		end
	end
	if p.Coins then
		ui:setCoins(p.Coins)
	end
	if p.Settings then
		ui:applySettings()
	end
	if p.PityCount then
		ui:setPity(p.PityCount)
	end
	if ui.items.Visible then
		ui:refreshItems()
	end
end

net:on("ProfileChanged", applyProfile)
net:on("RoomsChanged", function(list)
	ui:refreshRooms(list)
end)
net:on("MyRoom", function(info)
	ui:refreshMyRoom(info)
end)
net:on("OpenHost", function(d)
	if typeof(d) == "table" and typeof(d.roomId) == "number" then
		ui:openHost(d.roomId)
	end
end)
net:on("Notice", function(n)
	if typeof(n) == "table" and n.text then
		ui:toast(n.text, 6)
	end
end)

net:on("MatchState", function(info)
	if typeof(info) ~= "table" then
		return
	end
	if info.state == "InMatch" then
		state.match = info
		ui:showMode("match")
		ui:startTimer(info.timeLeft or GameConfig.MatchTime)
		fps:enter(info.weaponId or (state.profile and state.profile.EquippedWeaponId) or GameConfig.StarterWeaponId)
		fx:playBgm("battle")
		ui:toast("バトル スタート！ ぽんっと当ててね！", 2)
	elseif info.state == "Results" then
		state.match = nil
		fps:exit()
		ui:showMode("lobby")
		ui:showResults(info)
		fx:playBgm("lobby")
	elseif info.state == "Left" then
		state.match = nil
		fps:exit()
		ui:showMode("lobby")
		fx:playBgm("lobby")
	end
end)

net:on("Scoreboard", function(rows)
	ui:setScoreboard(rows)
end)

net:on("AmmoChanged", function(a)
	fps:serverAmmo(a)
end)

net:on("ShotFx", function(s)
	-- 他の人の魔法（自分の分は手元で先に出している）
	if typeof(s) ~= "table" or s.u == player.UserId then
		return
	end
	local shooter = Players:GetPlayerByUserId(s.u)
	local from = s.o
	local char = shooter and shooter.Character
	local wand = char and char:FindFirstChild("HeldWand") :: Model?
	if wand then
		from = (wand:GetBoundingBox()).Position
	end
	for _, e in s.e or {} do
		fx:shot(s.w, from, e)
		fx:burst(e, (WeaponConfig.get(s.w) or {}).Colors, false)
	end
end)

net:on("HitConfirm", function(h)
	ui:hitMarker(h.ko == true)
end)

net:on("Damaged", function(d)
	ui:setHp(d.hp or 0)
	ui:hurtFlash()
	fx:reveal(Players:GetPlayerByUserId(d.from))
end)

net:on("KOFeed", function(k)
	ui:addFeed(("💥 %s が %s を ぽんっ！"):format(k.byName, k.whoName))
	local victim = Players:GetPlayerByUserId(k.who)
	local vc = victim and victim.Character
	local root = vc and vc:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		fx:burst(root.Position, { Color3.fromRGB(255, 150, 200), Color3.fromRGB(255, 235, 140) }, true)
	end
	fx:play("pop")
	if k.who == player.UserId then
		fps:setAlive(false)
		ui:setDown(true, k.byName, k.respawn)
	end
end)

net:on("Respawned", function(r)
	fps:setAlive(true)
	ui:setDown(false)
	ui:setHp(r.hp or GameConfig.MaxHealth)
end)

net:on("Stamp", function(s)
	local p = Players:GetPlayerByUserId(s.u)
	local text = GameConfig.Stamps[s.i]
	if p and text then
		fx:stamp(p, text)
	end
end)

-- 最初の読み込み
task.spawn(function()
	for _ = 1, 20 do
		local r = net:invoke("GetProfile")
		if r.ok then
			applyProfile(r)
			break
		end
		task.wait(1)
	end
	local rr = net:invoke("RequestRooms")
	if rr.ok then
		ui:refreshRooms(rr.rooms)
		ui:refreshMyRoom(rr.my)
	end
end)

fx:playBgm("lobby")


--!strict
-- クライアントの入口：コントローラーを組み立て、サーバーからの通知を各画面へ流す。
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local SpecialConfig = require(Shared:WaitForChild("Config"):WaitForChild("SpecialConfig"))
local Img = require(Shared:WaitForChild("Img"))
local WeaponConfig = require(Shared:WaitForChild("Config"):WaitForChild("WeaponConfig"))
local RemoteRegistry = require(Shared:WaitForChild("Remotes"):WaitForChild("RemoteRegistry"))

local Controllers = script.Parent:WaitForChild("Controllers")
local FXController = require(Controllers:WaitForChild("FXController"))
local FPSController = require(Controllers:WaitForChild("FPSController"))
local UIController = require(Controllers:WaitForChild("UIController"))
local LobbyController = require(Controllers:WaitForChild("LobbyController"))

local player = Players.LocalPlayer
local net = RemoteRegistry.client()

local ctx: any = {
	net = net,
	state = { profile = nil, rooms = {}, myRoom = nil, scoreboard = {}, match = nil },
}
ctx.fx = FXController.new()
ctx.fps = FPSController.new(ctx)
ctx.ui = UIController.new(ctx)
ctx.lobby = LobbyController.new(ctx)
local ui, fps, fx, state = ctx.ui, ctx.fps, ctx.fx, ctx.state
ui.onPhoto = function()
	task.spawn(function()
		ctx.lobby:photo()
	end)
end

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
		state.myTeam = info.team
		ui:showMode("match")
		ui:startTimer(info.timeLeft or GameConfig.MatchTime, info.mode)
		fps:enter(info.weaponId or (state.profile and state.profile.EquippedWeaponId) or GameConfig.StarterWeaponId)
		fx:playBgm("battle")
		ui:teamIntro(info.team)
	elseif info.state == "TeamChanged" then
		state.myTeam = info.team
		ui:teamIntro(info.team)
	elseif info.state == "Results" then
		state.match = nil
		state.myTeam = nil
		fps:exit()
		ui:showMode("lobby")
		ui:showResults(info)
		state.lastResultsAt = os.clock()
		fx:playBgm("results")
	elseif info.state == "Left" then
		state.match = nil
		state.myTeam = nil
		fps:exit()
		ui:showMode("lobby")
		fx:playBgm("lobby")
	end
end)

net:on("Scoreboard", function(sb)
	if typeof(sb) ~= "table" then
		return
	end
	if sb.rows then
		ui:setScoreboard(sb.rows, sb.teams)
	else
		ui:setScoreboard(sb, nil)
	end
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

net:on("SpecialGauge", function(g)
	if typeof(g) ~= "table" then
		return
	end
	state.gauge = g.v or 0
	state.gaugeMax = g.max or 100
	ui:setGauge(state.gauge, state.gaugeMax)
end)

net:on("SpecialFx", function(s)
	if typeof(s) ~= "table" then
		return
	end
	if s.self then
		-- 自分だけ：体力・連射モード
		if s.hp then
			ui:setHp(s.hp)
		end
		if s.k == "Frenzy" and s.secs then
			fps:setFrenzy(s.secs)
		end
		return
	end
	fx:special(s)
	local sp = SpecialConfig.get(s.w)
	if sp then
		if s.u == player.UserId then
			ui:specialCutIn(sp.Name, s.w)
		else
			local who = Players:GetPlayerByUserId(s.u)
			ui:specialNotice(who and who.DisplayName or "?", sp.Name, s.w)
			ui:addFeed(("✨ %s の おうぎ「%s」！"):format(who and who.DisplayName or "?", sp.Name), (WeaponConfig.get(s.w) or {}).Colors and (WeaponConfig.get(s.w) :: any).Colors[1] or nil)
		end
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

local COLGOLD = Color3.fromRGB(255, 205, 70)
net:on("KOFeed", function(k)
	local T = GameConfig.Teams or {}
	local bi = k.byTeam and T[k.byTeam] and T[k.byTeam].Icon or "💥"
	local wi = k.whoTeam and T[k.whoTeam] and T[k.whoTeam].Icon or ""
	local ptsText = (k.pts and k.pts > 1) and (" +%d"):format(k.pts) or ""
	ui:addFeed(("%s %s が %s%s を ぽんっ！%s"):format(bi, k.byName, wi, k.whoName, ptsText), k.byTeam and T[k.byTeam] and T[k.byTeam].Color or nil)
	if k.shutdown then
		ui:addFeed(("🛑 %s が %s の れんぞく%d を ストップ！"):format(k.byName, k.whoName, k.shutdown), Color3.fromRGB(120, 180, 255))
	end
	if k.streak == 3 or k.streak == 5 or (k.streak and k.streak >= 7 and k.streak % 2 == 1) then
		ui:addFeed(("🔥 %s が %s"):format(k.byName, k.streak >= 5 and "とまらない！" or "トリプルぽんっ！"), Color3.fromRGB(255, 170, 60))
	end
	if k.by == player.UserId then
		local streakName = ({ [2] = "ダブル ぽんっ！", [3] = "トリプル ぽんっ！", [4] = "4れんぞく！" })[k.streak or 0]
		if (k.streak or 0) >= 5 then
			streakName = ("とまらない！ %dれんぞく"):format(k.streak)
		end
		if k.shutdown then
			ui:streakPop(("ストップ！ +%d"):format(k.pts or 1), Color3.fromRGB(120, 200, 255))
			fx:play("fanfare")
		elseif streakName then
			ui:streakPop(streakName .. ptsText, (k.streak or 0) >= 5 and Color3.fromRGB(255, 120, 80) or COLGOLD)
			fx:play((k.streak or 0) >= 3 and "legend" or "notice")
		elseif k.bonus then
			ui:streakPop("ぽんっ！" .. ptsText, COLGOLD)
		end
	end
	if k.teams then
		ui:setTeamScore(k.teams)
	end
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

net:on("MatchEvent", function(e)
	if typeof(e) ~= "table" then
		return
	end
	if e.kind == "Bonus" then
		ui:bonusTime(e.secs or 30, e.pts or 2)
	elseif e.kind == "BotJoin" then
		ui:addFeed(("🤖 NPC の %s が さんか！"):format(e.name or ""), Color3.fromRGB(170, 160, 200))
	elseif e.kind == "BotLeft" then
		ui:addFeed(("🤖 %s が バトンタッチ！ またね〜"):format(e.name or ""), Color3.fromRGB(170, 160, 200))
	elseif e.kind == "Pickup" then
		fx:play("coin")
		if e.item == "Heal" then
			if e.hp then
				ui:setHp(e.hp)
			end
			ui:streakPop("💗 げんき かいふく！", Color3.fromRGB(255, 130, 180))
		elseif e.item == "Speed" then
			ui:streakPop(("⭐ スピードアップ！ %dびょう"):format(e.secs or 8), Color3.fromRGB(255, 205, 60))
		elseif e.item == "Gauge" then
			ui:streakPop("🍬 おうぎゲージ アップ！", Color3.fromRGB(180, 140, 255))
		end
	end
end)

net:on("Progress", function(pg)
	state.progress = pg
	ui:setProgress(pg)
end)

net:on("ProgressEvent", function(e)
	if typeof(e) ~= "table" then
		return
	end
	if e.kind == "Login" then
		ui:showLogin(e.day or 1, e.coins or 0, e.rewards or {})
	elseif e.kind == "Mission" then
		ui:toast(("📋 ミッション クリア！「%s」 +%d コイン"):format(e.text or "", e.coins or 0), 4)
		fx:play("fanfare")
	elseif e.kind == "Level" then
		-- バトル中なら けっかの あとに 出す
		task.spawn(function()
			while state.match do
				task.wait(0.5)
			end
			task.wait(state.lastResultsAt and 3 or 0)
			ui:levelUp(e.level or 1, e.title or "", e.newTitle == true)
		end)
	end
end)

net:on("PassState", function(s)
	if typeof(s) == "table" then
		state.passes = s.owned
		ui:setPasses(s.owned)
	end
end)

net:on("LobbyFx", function(e)
	if typeof(e) == "table" and e.k == "bubble" and typeof(e.p) == "Vector3" then
		ctx.lobby:bubble(e.p, e.u == player.UserId)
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
		fx:stamp(p, text, Img.Stamps[s.i])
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


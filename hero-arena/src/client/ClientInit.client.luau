--!strict
-- クライアントの 入口。サーバーからの おしらせを 各コントローラーへ くばる。
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemoteRegistry = require(Shared:WaitForChild("Remotes"):WaitForChild("RemoteRegistry"))
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local EmoteConfig = require(Shared:WaitForChild("Config"):WaitForChild("EmoteConfig"))
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
local DiffConfig = require(Shared:WaitForChild("Config"):WaitForChild("DiffConfig"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local Mutation = require(Shared:WaitForChild("Mutation"))
local Gear = require(Shared:WaitForChild("Gear"))

local Controllers = script.Parent:WaitForChild("Controllers")
local FX = require(Controllers:WaitForChild("FXController"))
local Cam = require(Controllers:WaitForChild("CameraController"))
local FC = require(Controllers:WaitForChild("FighterController"))
local UI = require(Controllers:WaitForChild("UIController"))
local ArtLoad = require(Controllers:WaitForChild("ArtLoad"))
local Pose = require(Controllers:WaitForChild("Pose"))
local RaidFX = require(Controllers:WaitForChild("RaidFX"))
local SlimeFX = require(Controllers:WaitForChild("SlimeFX"))
local RaidConfig = require(Shared:WaitForChild("Config"):WaitForChild("RaidConfig"))
local BossConfig = require(Shared:WaitForChild("Config"):WaitForChild("BossConfig"))
local EvoConfig = require(Shared:WaitForChild("Config"):WaitForChild("EvoConfig"))

local player = Players.LocalPlayer
local myId = player.UserId

local clientNet = RemoteRegistry.client()
-- しんだん：クライアントの エラーを サーバーへ（さいしょの 8件）
do
	local sentN = 0
	game:GetService("ScriptContext").Error:Connect(function(msg: string, trace: string)
		if sentN < 8 then
			sentN += 1
			pcall(function()
				clientNet:send("ClientLog", ("ERR %s | %s"):format(msg, trace):sub(1, 390))
			end)
		end
	end)
end
local ctx: any = {
	net = clientNet,
	state = { job = GameConfig.DefaultJob, coins = 0, fighters = {} },
}
ctx.fx = FX.new()
ctx.cam = Cam.new(ctx)
ctx.fighter = FC.new(ctx)
-- ことば：プレイヤーの 言語の 翻訳を 先に 読みこむ
Lang.init()
if not Lang.isJa() then
	-- NPCの 名前ふだ（ビースト兵 など）も 訳す（自分の 画面だけ）
	local function hookHum(h: Instance)
		if not h:IsA("Humanoid") then
			return
		end
		local hum = h :: Humanoid
		local function fix()
			local n = hum.DisplayName
			local t = Lang.name(n)
			if t ~= n then
				hum.DisplayName = t
			end
		end
		fix()
		hum:GetPropertyChangedSignal("DisplayName"):Connect(fix)
	end
	for _, d in workspace:GetDescendants() do
		hookHum(d)
	end
	workspace.DescendantAdded:Connect(hookHum)
end
ctx.ui = UI.new(ctx)
ctx.slimes = SlimeFX.new(ctx)

local net = ctx.net
local ui = ctx.ui
local UIS = game:GetService("UserInputService")
local TOUCH = UIS.TouchEnabled and not UIS.KeyboardEnabled

local function applyProfile(p: any)
	if typeof(p) ~= "table" then
		return
	end
	local prof = ctx.state.profile or {}
	for k, v in p do
		prof[k] = v
	end
	ctx.state.profile = prof
	if p.Coins then
		ctx.state.coins = p.Coins
		ui:setCoins(p.Coins)
	end
	if p.Diamonds or p.Daily then
		ui.diamond:refresh()
		ui.avatar:refresh()
	end
	if p.Mastery then
		ui.mastery:refresh()
	end
	if p.Pets or p.Coins then
		ui.pet:refresh()
	end
	if p.Pass then
		ui.pass:refresh()
	end
	if p.OwnedEvo or p.EvoOn or p.Skins or p.SkinOn then
		ui:refreshEvo()
	end
	if typeof(p.OwnedJobs) == "table" then
		ui:setOwnedJobs(p.OwnedJobs)
	end
	if typeof(p.Story) == "table" then
		ui:setStory(p.Story, p.StoryHard, p.StoryVH)
	end
	ui:refreshQuests()
	ui.daily:refresh()
	if typeof(prof.Stats) == "table" then
		ui:setNewbie((tonumber(prof.Stats.Matches) or 0) == 0)
	end
	if typeof(p.Rank) == "table" then
		ui:setRank(p.Rank)
	end
	if p.Job and JobConfig.get(p.Job) then
		ctx.state.job = p.Job
		ui:setJob(p.Job)
	end
	if typeof(p.Settings) == "table" then
		local on = p.Settings.Music ~= false
		ctx.fx:setMusic(on)
		ui:setMusic(on)
		local sh = p.Settings.Shake ~= false
		ctx.fx.shakeOff = not sh
		ui:setShake(sh)
		local c3 = p.Settings.Cam3D == true
		if ctx.cam and (ctx.cam.is3D == true) ~= c3 then
			ctx.cam:set3D(c3)
		end
		ui:setCam3D(c3)
		if ctx.pet then
			ctx.pet.others = p.Settings.Pets ~= false
		end
		ui.pet:setOthers(p.Settings.Pets ~= false)
		ui:setPets(p.Settings.Pets ~= false)
	end
	if p.Guide then
		ui.guide:refresh()
	end
	ui:refreshShop()
	ui:refreshGacha()
	ui:refreshRaid()
end

local function call(name: string, ...): any
	local res = net:invoke(name, ...)
	if not res.ok then
		ui:error(res.err)
	end
	return res
end

function ctx:selectJob(id: string)
	if id == self.state.job then
		return
	end
	local res = call("SelectJob", id)
	if res.ok then
		applyProfile(res.profile)
		local jc = JobConfig.get(id)
		if jc then
			ui:notice(Lang.f("%s に変異！", jc.Name))
		end
	end
end

function ctx:refreshRooms()
	local res = net:invoke("GetRooms")
	if res.ok then
		ui:setRooms(res.rooms)
	end
end

function ctx:roomPeople(): { any }
	local res = net:invoke("RoomPeople")
	return res and res.ok and res.people or {}
end

function ctx:roomInvite(id: number): boolean
	return call("RoomInvite", id).ok == true
end

function ctx:roomCreate(id: number, stageId: string, max: number, bots: boolean, invite: { number }?, diff: number?, team: boolean?, items: boolean?, giant: boolean?, hazards: boolean?, twist: boolean?)
	if call("RoomCreate", id, stageId, max, bots, diff, team, items, giant, hazards, twist).ok then
		for _, uid in invite or {} do
			net:invoke("RoomInvite", uid)
		end
		ui:closeAll()
		local kind, n = GameConfig.roomKind(id)
		if kind == "vs" then
			ui:notice(Lang.f("ROOM %d を作ったよ！ 友だちを待とう", n), Art.UI.ic.door)
		else
			ui:notice("部屋を作ったよ！ 右の「スタート！」で出発", Art.UI.ic.door)
		end
	end
end

function ctx:roomJoin(id: number)
	if call("RoomJoin", id).ok then
		ui:closeAll()
		local kind, n = GameConfig.roomKind(id)
		if kind == "vs" then
			ui:notice(Lang.f("ROOM %d に入った！「準備OK」を押してね", n), Art.UI.ic.door)
		else
			ui:notice("部屋に入った！「準備OK」を押してね", Art.UI.ic.door)
		end
	end
end

function ctx:claimQuest(id: string)
	local res = call("ClaimQuest", id)
	if res.ok then
		applyProfile(res.profile)
		ui:notice(Lang.f("報酬コイン +%d", res.reward or 0), Art.UI.ic.gift)
		ctx.fx:play("cheer", 1.2, 0.6)
	end
end

function ctx:claimDaily(id: string)
	local res = call("ClaimDaily", id)
	if res.ok then
		applyProfile(res.profile)
		if res.diamonds then
			ui:notice(Lang.f("ダイヤ +%d", res.diamonds), Art.Dia.one)
		else
			ui:notice(Lang.f("報酬コイン +%d", res.reward or 0), Art.UI.ic.gift)
		end
		ctx.fx:play("cheer", 1.2, 0.6)
	end
	return res
end

-- ちょうはつ・スタンプ
ctx.PetConfig = require(Shared:WaitForChild("Config"):WaitForChild("PetConfig"))
ctx.Mastery = require(Shared:WaitForChild("Config"):WaitForChild("MasteryConfig"))
local function playEmote(model: Model?, id: string, job: string?)
	local e = EmoteConfig.get(id)
	if not e or not model then
		return
	end
	if e.Pose == "sig" then
		Pose.show(model, "sig", job, EmoteConfig.time(e), function(n: string, p: number?, v: number?)
			ctx.fx:play(n, p, v)
		end)
		return
	end
	Pose.emote(model, e.Pose or "flex", EmoteConfig.TauntTime, true)
	ui:showStamp(model, id)
	ctx.fx:play(e.Kind == "taunt" and "swing" or "click", e.Kind == "taunt" and 0.7 or 1.4, 0.5)
end

function ctx:emote(id: string)
	local e = EmoteConfig.get(id)
	if not e then
		return
	end
	if e.Pose == "sig" and not ctx.Mastery.canPose((ctx.state.profile or {}).Mastery or { XP = {} }, ctx.state.job) then
		ui:notice(Lang.f("専用ポーズは、使っているタイプの熟練度Lv.%dで使えるよ", ctx.Mastery.PoseLevel), Art.UI.ic.medal)
		return
	end
	local fc = ctx.fighter
	local now = os.clock()
	if fc.frozen or now < fc.busyUntil or now < fc.stunUntil then
		return
	end
	fc.busyUntil = now + EmoteConfig.time(e)
	local res = net:invoke("DoEmote", id)
	if res.ok then
		playEmote(player.Character, id, ctx.state.job)
	else
		fc.busyUntil = 0
	end
end

net:on("Emote", function(info: any)
	if typeof(info) == "table" then
		playEmote(ctx.cam:modelOf(info.id), tostring(info.emote), info.job)
	end
end)

function ctx:storyStart(chapter: string, stage: number, diff: number?)
	if call("StoryStart", chapter, stage, diff).ok then
		ui:closeAll()
	else
		ui:transitionEnd()
		ui:openStory()
	end
end

function ctx:roomLeave()
	call("RoomLeave")
end

function ctx:roomReady(on: boolean)
	call("RoomReady", on)
end

function ctx:roomTeam(t: number)
	call("RoomTeam", t)
end

function ctx:roomStart()
	call("RoomStart")
end

function ctx:buyAura(id: string)
	local res = call("BuyAura", id)
	if res.ok then
		applyProfile(res.profile)
		ctx.fx:play("cheer", 1.2, 0.5)
		ui:notice("オーラをゲット！", Art.UI.ic.aura)
		if ui.raidWin.Visible then
			ui.raid:refresh(ctx:raidInfo())
		end
	end
end

-- コインショップ：KO演出と 日替わり
function ctx:buyShop(id: string)
	local res = call("ShopBuy", id)
	if res.ok then
		applyProfile(res.profile)
		ctx.fx:play("cheer", 1.2, 0.5)
		ui:notice("手に入れて装備したよ！", Art.UI.ic.shop)
	end
	return res
end

function ctx:leaveSpectate()
	net:send("LeaveSpectate")
end

-- しあいの とちゅうで 退会（じぶんだけ リザルト → OK で ロビー）
function ctx:practice(on: boolean, job: string?)
	return call("Practice", on, job)
end

-- 動かして おぼえる チュートリアル：練習部屋へ 入って はじめる
function ctx:startTutorial()
	local t = ui.tutorial
	if t.on or t.pending then
		return
	end
	if ui.practice.on then
		t:start()
		return
	end
	t.pending = true
	local res = net:invoke("Practice", true)
	if not res.ok then
		t.pending = false
		ui:error(res.err)
	end
end

function ctx:practiceSet(act: string, n: number?)
	return call("PracticeSet", act, n)
end

function ctx:quitMatch()
	return call("QuitMatch")
end

-- 日替わりレイド
function ctx:resultsOk()
	net:send("ResultsOk")
end

-- 進化アバターを 買う・切りかえる
function ctx:buyEvo(id: string)
	local res = call("BuyEvo", id)
	if res.ok then
		applyProfile(res.profile)
		ctx.fx:play("cheer", 1.2, 0.7)
	end
	return res
end

-- フレンドに おくる・じぶんの 雨
function ctx:giftList(id: string)
	return net:invoke("GiftList", id)
end
function ctx:giftEvo(id: string, uid: string)
	local res = call("GiftEvo", id, uid)
	if res.ok then
		applyProfile(res.profile)
		ctx.fx:play("cheer", 1.2, 0.7)
	end
	return res
end
function ctx:newsSeen()
	return net:invoke("NewsSeen")
end
function ctx:offerSeen()
	return net:invoke("OfferSeen")
end
function ctx:ownRain()
	local res = call("OwnRain")
	if res.ok then
		applyProfile(res.profile)
	end
	return res
end

-- シーズンパス
function ctx:passBuy()
	local res = net:invoke("PassBuy")
	if res.ok then
		applyProfile(res.profile)
	end
	return res
end
function ctx:passClaim(lane: string, tier: number)
	local res = net:invoke("PassClaim", lane, tier)
	if res.ok then
		applyProfile(res.profile)
	end
	return res
end

function ctx:masteryEquip(job: string, kind: string, lv: number)
	local res = call("MasteryEquip", job, kind, lv)
	if res.ok then
		applyProfile(res.profile)
		ctx.fx:play("charge", 1.4, 0.6)
	end
	return res
end

function ctx:equipEvo(id: string, on: boolean)
	local res = call("EquipEvo", id, on)
	if res.ok then
		applyProfile(res.profile)
		ctx.fx:play("charge", 1.4, 0.6)
	end
	return res
end

-- ダイヤで 今日の 報酬を +1回
function ctx:buyRun(kind: string)
	local res = call("BuyRun", kind)
	if res.ok then
		applyProfile(res.profile)
		ctx.fx:play("cheer", 1.2, 0.5)
		ui:notice("報酬つきの回数を +1", Art.Dia.ticket)
	end
	return res
end

function ctx:raidInfo()
	local res = net:invoke("RaidInfo")
	return res and res.ok and res.info or nil
end

function ctx:raidJoin(on: boolean)
	local res = call("RaidJoin", on)
	if res.ok and on then
		ctx.fx:play("countdown", 1.3)
		ui:notice("レイドの仲間を探しています…", Art.Raid.Gate)
	end
	return res
end

-- スライム・ラッシュ（コインかせぎ）
function ctx:farmInfo()
	local res = net:invoke("FarmInfo")
	return res and res.ok and res.info or nil
end

function ctx:farmJoin(on: boolean)
	local res = call("FarmJoin", on)
	if res.ok and on then
		ctx.fx:play("countdown", 1.3)
		ui:notice("スライム・ラッシュの仲間を待っています…", Art.Icon.coin)
	end
	return res
end

-- チーム
ctx.myId = myId
function ctx:clan(name: string, ...)
	return net:invoke(name, ...)
end

-- ランキング（自分の BP・上位10人）
function ctx:getRanking()
	local res = net:invoke("GetRanking")
	return res and res.ok and res.info or nil
end

-- 友だちを 招待（Roblox の 招待画面）
local SocialService = game:GetService("SocialService")
function ctx:invite()
	local ok, can = pcall(function()
		return SocialService:CanSendGameInviteAsync(Players.LocalPlayer)
	end)
	if ok and can then
		pcall(function()
			SocialService:PromptGameInvite(Players.LocalPlayer)
		end)
	else
		ui:notice("今は招待できないよ", Art.UI.ic.warn)
	end
end

-- すぐ遊ぶ：NPCで うめて すぐ 対戦（ほかの人も 数秒 まって いっしょに）
function ctx:quickPlay(on: boolean)
	local res = call("QuickPlay", on)
	if res.ok then
		ui:setQuickQueue({ inQueue = res.inQueue == true, left = res.inQueue and GameConfig.Match.QueueWait or nil })
		if res.inQueue then
			ctx.fx:play("countdown", 1.3)
		end
	end
	return res
end

net:on("Queue", function(info: any)
	if typeof(info) == "table" then
		ui:setQuickQueue(info)
	end
end)

net:on("RaidQueue", function(info: any)
	if typeof(info) == "table" then
		ui.raid:setQueue(info)
	end
end)

net:on("FarmQueue", function(info: any)
	if typeof(info) == "table" then
		ui.farm:setQueue(info)
	end
end)

net:on("FarmFx", function(info: any)
	if typeof(info) ~= "table" then
		return
	end
	if info.kind == "hit" then
		ctx.slimes:hit(info)
		local heavy = info.heavy == true
		-- 当たりの 火花・音は ふつうの わざと おなじ
		pcall(function()
			ctx.fx:hit({ pos = info.pos, heavy = heavy, job = info.job, fx = info.fx, power = heavy and 80 or 40 }, info.by == myId)
		end)
		if info.by == myId then
			pcall(function()
				ctx.fighter:hitStop(heavy and 0.07 or 0.04)
			end)
		end
	elseif info.kind == "pop" then
		ctx.slimes:pop(info)
	elseif info.kind == "bump" then
		ctx.fx:play("pop", 0.6, 0.5)
	end
end)

net:on("GiantFx", function(info: any)
	local m = typeof(info) == "table" and ctx.cam:modelOf(info.id)
	if not m then
		return
	end
	if info.kind == "grow" then
		local jc = JobConfig.get(info.job)
		RaidFX.giant(m, jc and jc.Color or Color3.fromRGB(255, 120, 80))
		ctx.fx.shake = math.max(ctx.fx.shake, 1.2)
		ctx.fx:play("charge", 0.6, 1)
		task.delay(0.6, function()
			ctx.fx:play("bigBoom", 0.8, 0.9)
		end)
	elseif info.kind == "down" then
		RaidFX.giant(m, Color3.fromRGB(255, 200, 90), true)
		ctx.fx.shake = math.max(ctx.fx.shake, 1.6)
		ui:bigText(info.id == myId and "たおされた…" or "巨大ミュータント撃破！", Color3.fromRGB(255, 220, 60), 2)
		ctx.fx:play("cheer", 1, 0.9)
	end
end)
net:on("RaidFx", function(info: any)
	if typeof(info) ~= "table" then
		return
	end
	local m = ctx.cam:modelOf(info.id)
	if info.kind == "warn" then
		RaidFX.warn(info, m)
		ctx.fx:play("countdown", 0.7, 0.35)
	elseif info.kind == "impact" then
		local sh = RaidFX.impact(info, m)
		ctx.fx.shake = math.max(ctx.fx.shake, sh)
		ctx.fx:play("heavy", 0.7 + math.random() * 0.1)
	elseif info.kind == "enrage" then
		RaidFX.enrage(m, info.boss)
		ctx.fx.shake = math.max(ctx.fx.shake, 1.4)
		ui:bigText("暴走！", Color3.fromRGB(255, 60, 80), 1.4)
		ctx.fx:play("heavy", 0.5)
	elseif info.kind == "down" then
		RaidFX.down(m, info.boss)
		ctx.fx.shake = math.max(ctx.fx.shake, 1.6)
		ui:bigText("BOSS DOWN!", Color3.fromRGB(255, 220, 60), 2)
		ctx.fx:play("cheer", 1, 0.9)
	end
end)

function ctx:equipAura(id: string)
	local res = call("EquipAura", id)
	if res.ok then
		applyProfile(res.profile)
	end
end

-- ％の 数字の きせかえ
function ctx:buyNumber(id: string)
	local res = call("BuyNumber", id)
	if res.ok then
		applyProfile(res.profile)
		ctx.fx:play("cheer", 1.2, 0.5)
		ui:notice("ナンバーをゲット！", Art.UI.ic.aura)
	end
end

function ctx:equipNumber(id: string)
	local res = call("EquipNumber", id)
	if res.ok then
		applyProfile(res.profile)
	end
end

-- ガチャ（結果は サーバーが きめる）
function ctx:gachaPull(mode: string, banner: string?)
	local res = net:invoke("GachaPull", mode, banner)
	if res and res.ok then
		applyProfile(res.profile)
	end
	return res
end

function ctx:gachaPity(id: string)
	local res = net:invoke("GachaPity", id)
	if res and res.ok then
		applyProfile(res.profile)
	end
	return res
end

function ctx:gachaEquip(slot: string, id: string)
	local res = call("GachaEquip", slot, id)
	if res.ok then
		applyProfile(res.profile)
	end
	return res
end

function ctx:petEquip(id: string)
	local res = net:invoke("PetEquip", id)
	if res and res.ok then
		applyProfile(res.profile)
	end
	return res
end
function ctx:petBuy(id: string)
	local res = net:invoke("PetBuy", id)
	if res and res.ok then
		applyProfile(res.profile)
	end
	return res
end
function ctx:petEgg(id: string, pick: string)
	local res = net:invoke("PetEgg", id, pick)
	if res and res.ok then
		applyProfile(res.profile)
	end
	return res
end
function ctx:petHatch()
	return net:invoke("PetHatch") -- 絵が かえってから 画面が profile を 入れる
end
-- 進化した ペットに 乗って いるか（ロビーだけ）
ctx.riding = function(): boolean
	local c = player.Character
	return c ~= nil and c:GetAttribute("HA_Ride") == true and player:GetAttribute("HA_PetLane") ~= true
end
function ctx:setRide(on: boolean)
	local c = player.Character
	if not c or ctx.rideBusy then
		return
	end
	if not on then
		c:SetAttribute("HA_Ride", nil) -- 先に おりて 見せる
	end
	ctx.rideBusy = true
	task.spawn(function()
		local res = net:invoke("PetRide", on)
		ctx.rideBusy = false
		if on and res and res.ok then
			ctx.fx:play("jump", 0.8, 0.6)
		elseif on then
			ui:error(res and res.err or "LOADING")
		end
	end)
end
function ctx:applyPets(p: any)
	applyProfile(p)
end
function ctx:setPets(on: boolean)
	if ctx.state.profile and ctx.state.profile.Settings then
		ctx.state.profile.Settings.Pets = on
	end
	ctx.pet.others = on
	ui.pet:setOthers(on)
	ui:setPets(on)
	net:invoke("SetPets", on)
end

function ctx:setCam3D(on: boolean)
	if ctx.state.profile and ctx.state.profile.Settings then
		ctx.state.profile.Settings.Cam3D = on
	end
	ctx.cam:set3D(on)
	ui:setCam3D(on)
	player:SetAttribute("HA_Cam3D", on)
	net:invoke("SetCam3D", on)
end

function ctx:setShake(on: boolean)
	ctx.fx.shakeOff = not on
	ui:setShake(on)
	net:invoke("SetShake", on)
end

function ctx:setMusic(on: boolean)
	ctx.fx:setMusic(on)
	ui:setMusic(on)
	net:invoke("SetMusic", on)
end

function ctx:adminDo(act: string, a: string?, all: boolean?)
	return net:invoke("AdminDo", act, a, all)
end

function ctx:redeemCode(code: string)
	return net:invoke("RedeemCode", code)
end

function ctx:guideStart(job: string)
	return call("GuideStart", job)
end

function ctx:guideFriend()
	return net:invoke("GuideFriend")
end

function ctx:tutorialDone()
	local prof = ctx.state.profile
	if prof and prof.Tutorial == false then
		prof.Tutorial = true
		net:invoke("TutorialDone")
	end
end

-- ロビーの ゲート：へやの ようすを 書く ＆ 前に 立ったら ボタンを 出す
local gates: { [number]: { part: BasePart, label: TextLabel?, portal: BasePart? } } = {}
local function findGates()
	local lobby = workspace:FindFirstChild("Stages") and workspace.Stages:FindFirstChild("Lobby")
	if not lobby then
		return
	end
	for _, d in lobby:GetDescendants() do
		local id = d:GetAttribute("GateId")
		if typeof(id) == "number" and d:IsA("BasePart") then
			local g = gates[id] or { part = d }
			if d.Name == "GatePortal" then
				g.portal = d
				g.part = d
			elseif d.Name == "GateSign" then
				g.label = d:FindFirstChildWhichIsA("TextLabel", true)
			end
			gates[id] = g
		end
	end
end

local GATE_COLOR = { Empty = Color3.fromRGB(120, 120, 140), Recruiting = Color3.fromRGB(110, 255, 90), InMatch = Color3.fromRGB(255, 70, 80) }
function ctx:updateGates(list: { any })
	findGates()
	for _, r in list do
		local g = gates[r.id]
		if g then
			if g.label then
				if r.state == "Empty" then
					g.label.Text = Lang.f("ROOM %d\n空き", r.id)
				elseif r.state == "InMatch" then
					g.label.Text = Lang.f("ROOM %d\n対戦中", r.id)
				else
					g.label.Text = Lang.f("ROOM %d\n募集中 %d/%d", r.id, r.count, r.max)
				end
			end
			if g.portal then
				g.portal.Color = GATE_COLOR[r.state] or GATE_COLOR.Empty
			end
		end
	end
end

-- ロビーの ガチャ ポッド：中に「ガチャで なれる すがたの じぶん」を うかべる
local podHolo: BasePart? = nil
local function findPod(): BasePart?
	if podHolo and podHolo.Parent then
		return podHolo
	end
	local lobby = workspace:FindFirstChild("Stages") and workspace.Stages:FindFirstChild("Lobby")
	local h = lobby and lobby:FindFirstChild("PodHolo", true)
	podHolo = (h and h:IsA("BasePart")) and h or nil
	return podHolo
end

task.spawn(function()
	local GachaConfig = require(Shared:WaitForChild("Config"):WaitForChild("GachaConfig"))
	local GachaUI = require(Controllers:WaitForChild("GachaUI"))
	local model: Model? = nil
	local idx, changed = 0, -100
	local RunService = game:GetService("RunService")
	RunService.RenderStepped:Connect(function()
		local h = podHolo
		if not h or not h.Parent or ui.mode ~= "lobby" then
			if model then
				model:Destroy()
				model = nil
			end
			return
		end
		local t = os.clock()
		if not model or t - changed > 7 then
			if model then
				model:Destroy()
				model = nil
			end
			if player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
				idx = idx % #GachaConfig.Pickup + 1
				local it = GachaConfig.get(GachaConfig.Pickup[idx])
				model = it and GachaUI.avatar(it.Ref :: string, false) or nil
				if model then
					pcall(function()
						(model :: Model):ScaleTo(1.5)
					end)
					model.Name = "PodAvatar"
					model.Parent = workspace
				end
			end
			changed = t
		end
		if model then
			model:PivotTo(CFrame.new(h.Position + Vector3.new(0, -0.6 + math.sin(t * 1.4) * 0.3, 0)) * CFrame.Angles(0, t * 0.8, 0))
		end
	end)
end)

task.spawn(function()
	while true do
		task.wait(0.25)
		local near = nil
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and ui.mode == "lobby" and not ui.myRoom then
			findGates()
			for id, g in gates do
				if g.portal and math.abs(root.Position.X - g.portal.Position.X) < 4 and math.abs(root.Position.Y - g.portal.Position.Y) < 7 then
					near = id
				end
			end
			local pod = findPod()
			if pod and math.abs(root.Position.X - pod.Position.X) < 5 and math.abs(root.Position.Y - pod.Position.Y) < 10 then
				near = 0
			end
			local rp = workspace:FindFirstChild("RaidPortal", true)
			if rp and rp:IsA("BasePart") and math.abs(root.Position.X - rp.Position.X) < 6 and math.abs(root.Position.Y - rp.Position.Y) < 11 then
				near = -1
			end
			local sp = workspace:FindFirstChild("StoryPortal", true)
			if sp and sp:IsA("BasePart") and math.abs(root.Position.X - sp.Position.X) < 5.5 and math.abs(root.Position.Y - sp.Position.Y) < 10 then
				near = -2
			end
			local fp = workspace:FindFirstChild("FarmPortal", true)
			if fp and fp:IsA("BasePart") and math.abs(root.Position.X - fp.Position.X) < 5.5 and math.abs(root.Position.Y - fp.Position.Y) < 10 then
				near = -3
			end
			local pp = workspace:FindFirstChild("PracticePortal", true)
			if pp and pp:IsA("BasePart") and math.abs(root.Position.X - pp.Position.X) < 5.5 and math.abs(root.Position.Y - pp.Position.Y) < 10 then
				near = -4
			end
			-- ロビーの 練習人形の 前：練習部屋へ
			if not near and math.abs(root.Position.Y - StageConfig.LobbyCenter.Y - 3) < 7 then
				for _, x in StageConfig.Lobby.Dummies do
					if math.abs(root.Position.X - StageConfig.LobbyCenter.X - x) < 6 then
						near = -4
					end
				end
			end
		end
		ui:setGatePrompt(near)
	end
end)

----------------------------------------------------------------- サーバーから
net:on("ProfileChanged", applyProfile)
net:on("GachaNews", function(info: any)
	if ui.gacha and typeof(info) == "table" then
		ui.gacha:news(info)
	end
end)

-- 奥義：カットインと カメラの よせ
function ctx:onUlt(id: number, job: string, model: Model?)
	local mv = JobConfig.move(job, "ult")
	if not mv then
		return
	end
	ui:ultRelease(job)
	ctx.cam:focus(model, mv.Startup + 0.2)
	-- れんだ〜とどめは ひいて、大演出を ぜんぶ 見せる
	ctx.cam:wide(mv.Startup + 0.2, mv.Active + 0.55 * (mv.T or 1))
end

-- 奥義の 時間停止：みんな 止まり、はなつ 人に オーラ
function ctx:ultFreeze(id: number, job: string, model: Model?, dur: number)
	ui:ultFreeze(job, dur)
	ctx.fx:ultFreeze(model, job, dur)
	ctx.cam:focus(model, dur + 0.5)
end

-- 変身が とける：鎧が パリーンと われる
net:on("PowerEnd", function(info: any)
	if typeof(info) == "table" then
		ctx.fx:shed(ctx.cam:modelOf(info.id), info.job)
	end
end)

-- 熟練度が ふえた（けっかの あいだに お知らせ）
-- シーズンパスの ポイント（レベルが 上がった ときだけ しらせる）
net:on("PassUp", function(info: any)
	if typeof(info) == "table" and info.to and info.from and info.to > info.from then
		task.delay(3.6, function()
			ctx.fx:play("cheer", 1.3, 0.5)
			ui:notice(Lang.f("シーズンパスが Lv.%d に上がった！", info.to), Art.UI.ic.ps_icon)
		end)
	end
end)

net:on("MasteryUp", function(info: any)
	local j = typeof(info) == "table" and JobConfig.get(info.job)
	if not j then
		return
	end
	task.delay(1, function()
		if info.to > info.from then
			ctx.fx:play("cheer", 1.2, 0.5)
			ui:notice(Lang.f("%sの熟練度が Lv.%d に上がった！", Lang.t(j.Name), info.to), Art.Type[info.job])
		else
			ui:notice(Lang.f("%sの熟練度 +%d", Lang.t(j.Name), info.gain), Art.Type[info.job])
		end
	end)
end)

-- ストーリーの ボス：奥義の あと 覚醒
net:on("BossAwake", function(info: any)
	local b = typeof(info) == "table" and BossConfig.get(info.boss)
	if not b then
		return
	end
	local col = Color3.fromHex(b.Awake)
	RaidFX.awake(ctx.cam:modelOf(info.id), col, info.on == true)
	if info.on then
		ctx.fx.shake = math.max(ctx.fx.shake, 1.1)
		ui:bigText("覚醒！", col, 1.2)
		ctx.fx:play("heavy", 0.55)
	end
end)

-- 最終ステージ：もって いなくても 進化した すがたで はじまる
net:on("EvoIntro", function(info: any)
	local e = typeof(info) == "table" and EvoConfig.get(info.job)
	if e then
		task.delay(GameConfig.Match.Countdown + (GameConfig.Match.StoryIntro or 0) + 0.6, function() -- 3・2・1・GO の あと
			ui:bigText("進化！", Color3.fromRGB(255, 230, 120), 1.6)
			ui:notice(Lang.f("最終ステージだけの進化アバター「%s」！", Lang.t(e.Name)), Art.UI.ic.dna)
			ctx.fx:play("cheer", 1.1, 0.7)
		end)
	end
end)

net:on("UltFreeze", function(info: any)
	if typeof(info) ~= "table" then
		return
	end
	local dur = math.clamp(tonumber(info.dur) or 0.8, 0, 2)
	ctx.fighter:timeStop(dur)
	ctx.hazard.pause(dur)
	ctx.pet.act(ctx.cam:modelOf(info.id), "ult")
	ctx:ultFreeze(info.id, info.job, ctx.cam:modelOf(info.id), dur)
end)

-- ペット：試合の できごとに 合わせて しぐさを する
ctx.pet = require(Controllers:WaitForChild("PetFX"))
ctx.pet.mine = player.Character
player.CharacterAdded:Connect(function(c)
	ctx.pet.mine = c
end)
ctx.pet.onPet = function(c)
	local s = ctx.state.profile and ctx.state.profile.Pets
	if c ~= player.Character or not s or ctx.petRubFull then
		return
	end
	task.spawn(function()
		local res = net:invoke("PetStroke")
		if res and res.ok then
			applyProfile(res.profile)
		elseif res and not res.err then
			ctx.petRubFull = true -- きょうは もう ふえない（1時間 したら また きく）
			task.delay(3600, function()
				ctx.petRubFull = nil
			end)
		end
	end)
end
net:on("PetUp", function(info: any)
	if typeof(info) ~= "table" then
		return
	end
	local d = ctx.PetConfig.get(info.id)
	if d and info.lv then
		task.delay(1.2, function() -- ロビーに もどった ところ
			ctx.fx:play("cheer", 1.3, 0.6)
			if info.lv >= ctx.PetConfig.Evolve then
				ui:notice(Lang.f("%sが %sに進化した！ ロビーで乗れるよ", Lang.t(d.Name), Lang.t(d.Name2)), Art.Pet[d.Id .. "2"])
				return
			end
			ui:notice(Lang.f(info.lv == ctx.PetConfig.Gesture and "%sのなつき度が Lv.%d！ 新しいしぐさを覚えた" or "%sのなつき度が Lv.%d に上がった！", Lang.t(d.Name), info.lv), Art.Pet[d.Id])
		end)
	end
	if info.ready then
		task.delay(d and info.lv and 3.9 or 1.2, function()
			ctx.fx:play("cheer", 1.4, 0.6)
			ui:notice("たまごがかえりそう！ ペット画面を見てみよう", Art.Pet.egg)
		end)
	end
end)
ctx.pet.start()

ctx.hazard = require(Controllers:WaitForChild("HazardFX"))
net:on("Hazard", function(info: any)
	local name = ctx.hazard.on(info, function(n: string, p: number?, v: number?)
		ctx.fx:play(n, p, v)
	end)
	if name then
		ui:notice(string.format(Lang.t("仕掛け：%s！ 光った床からはなれよう"), Lang.t(name))) -- 試合で 1回だけ
	end
end)

local ItemFX = require(Controllers:WaitForChild("ItemFX"))
net:on("Item", function(info: any)
	ItemFX.on(info, function(n: string, p: number?, v: number?)
		ctx.fx:play(n, p, v)
	end, function(id: any)
		return ctx.cam:modelOf(id)
	end)
	if info.e == "drop" and info.k == "rainbow" then
		ui:notice("虹色カプセルが落ちてくる！ 攻撃して割ろう", Art.Item.rainbow)
	end
	for _, id in info.hit or {} do
		local dur = tonumber(info.dur) or 3
		ctx.fx:slowMark(ctx.cam:modelOf(id), dur)
		if id == myId then
			ctx.fighter.slowUntil = math.max(ctx.fighter.slowUntil or 0, os.clock() + dur)
		end
	end
end)

net:on("Fighters", function(info: any)
	ctx.state.fighters = info.list or {}
	for _, f in ctx.state.fighters do
		if f.id == myId then
			ctx.state.meter = f.meter or 0
			ctx.fighter.boostUntil = f.it and f.it.s and os.clock() + f.it.s or 0
		end
	end
	ItemFX.status(ctx.state.fighters)
	ui:setFighters(ctx.state.fighters)
end)

-- シャドウは うごく たびに 影の 分身が のこる（じぶんも ほかの 人も）
do
	local acc = 0
	game:GetService("RunService").Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.085 then
			return
		end
		acc = 0
		local list = {}
		local me = player.Character
		if me and ctx.state.job == "shadow" then
			table.insert(list, me)
		end
		for _, f in ctx.state.fighters or {} do
			if f.job == "shadow" and f.id ~= myId and not f.dead then
				local m = ctx.cam:modelOf(f.id)
				if m then
					table.insert(list, m)
				end
			end
		end
		for _, m in list do
			local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and not root.Anchored then
				local v = root.AssemblyLinearVelocity
				if v.Magnitude > 9 then
					pcall(function()
						ctx.fx:shadowTrail(m, v)
					end)
				end
			end
		end
	end)
end

net:on("Swing", function(info: any)
	ctx.replay:event("swing", info)
	local m = ctx.cam:modelOf(info.id)
	local root = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
	-- タメ はじめ（ほかの 人）
	if info.key == "chargeStart" then
		local cm = JobConfig.move(info.job, "charge")
		if root and cm then
			ctx.fx:chargeStart(m, info.job)
			Pose.play(m, cm.Fx or "punch", JobConfig.Charge.Max, cm.Active, cm.Recovery)
		end
		return
	end
	local mv = JobConfig.live(JobConfig.move(info.job, info.key), m)
	if root and mv then
		ctx.fx:swing(root.Position, info.job, info.key, info.facing, m, tonumber(info.lvl))
		if info.key == "ult" then
			ctx:onUlt(info.id, info.job, m)
		end
		Pose.play(m, mv.Fx or "punch", mv.Startup, mv.Active, mv.Recovery)
	end
end)

net:on("AirJumpFx", function(info: any)
	local m = ctx.cam:modelOf(info.id)
	local jc = JobConfig.get(info.job)
	if m and jc then
		ctx.fx:hop(m, info.job)
		Pose.hop(m, info.job)
	end
end)

net:on("HitFx", function(info: any)
	ctx.replay:event("hit", info)
	ctx.fx:hit(info, info.victim == myId or info.attacker == myId)
	-- 手ごたえ：当てた人は 一瞬 止まる、当たった人は 白く 光る
	local hs = Pose.stopOf(info.fx, info.heavy == true)
	if info.attacker == myId and not info.boss then
		pcall(function()
			ctx.fighter:hitStop(hs)
		end)
	end
	pcall(function()
		local am = ctx.cam:modelOf(info.attacker)
		local vm = ctx.cam:modelOf(info.victim)
		ctx.fx:diveCancel(vm)
		if am and info.attacker ~= myId then
			Pose.hold(am, hs)
		end
		if vm then
			ctx.fx:hitFlash(vm, info.heavy == true)
			if info.heavy == true then
				ctx.pet.act(vm, "hurt")
			end
			if typeof(info.slow) == "number" then
				ctx.fx:slowMark(vm, info.slow)
			end
			-- なぐられた 場所と むきで のけぞりかたが かわる
			local vr = vm:FindFirstChild("HumanoidRootPart") :: BasePart?
			if vr and typeof(info.trip) == "number" then
				Pose.trip(vm, info.trip, hs)
				ctx.fx:trip(vm, info.trip)
			elseif vr and not info.boss and typeof(info.pos) == "Vector3" then
				Pose.hurt(vm, info.pos.Y - vr.Position.Y, info.dir, tonumber(info.power) or 30, hs)
			end
		end
	end)
	-- つよい 一撃：カメラが 一瞬 グッと よる（じぶんが からむ ときだけ）
	if (info.attacker == myId or info.victim == myId) and hs >= 0.11 and (info.heavy or info.ko or (tonumber(info.power) or 0) >= 60) and typeof(info.pos) == "Vector3" then
		ctx.cam:punch(info.pos, hs)
	end
	if info.attacker == myId and tonumber(info.dmg) then
		ui.practice:hit(tonumber(info.dmg) :: number)
		ui.tutorial:event("hit")
	end
	if info.attacker == myId and tonumber(info.combo) then
		ui:combo(tonumber(info.combo) :: number)
	end
end)

-- ガード（かまえ・うけ・ブレイク）
net:on("GuardFx", function(info: any)
	local m = ctx.cam:modelOf(info.id)
	local mine = info.id == myId
	if mine then
		pcall(function()
			ctx.fighter:onGuard(info)
		end)
	end
	if not m then
		return
	end
	if info.broke then
		ctx.fx:guardBreak(m, info.pos)
		if mine then
			ui:bigText("GUARD BREAK!", Color3.fromRGB(255, 120, 80), 1)
		else
			Pose.release(m)
		end
	elseif info.block then
		ctx.fx:guardBlock(m, info.pos, tonumber(info.gp), info.heavy == true)
	elseif not mine then
		-- ほかの 人の かまえ（じぶんの 見た目は じぶんで 出している）
		if info.on then
			local jc = JobConfig.get(info.job)
			ctx.fx:guardOn(m, jc and jc.Color, tonumber(info.gp))
			Pose.sustain(m, "guard")
		else
			ctx.fx:guardOff(m)
			Pose.release(m)
		end
	end
end)

net:on("Launch", function(info: any)
	ctx.fighter:onLaunch(info)
end)

net:on("Proj", function(info: any)
	ctx.fx:proj(info)
end)

net:on("KO", function(info: any)
	info.mine = info.id == myId or info.by == myId -- かんけいない 人には ひかえめに
	ctx.replay:onKO(info)
	ctx.fx:ko(info, ctx.cam.blast)
	ui:feedKO(info)
	if info.id == myId then
		ui:bigText("KO!", Color3.fromRGB(255, 80, 80), 1)
	elseif info.by == myId then
		ui:bigText("NICE KO!", Color3.fromRGB(120, 255, 120), 1)
		ui.tutorial:event("ko")
	end
end)

local function toLobby()
	ItemFX.clear()
	ctx.hazard.clear()
	if ui.mode ~= "lobby" then
		ui:transition("ロビー", 0.45)
		ui:setMode("lobby")
	end
	ctx.fighter:setFrozen(false)
	ctx.fx:playBgm("lobby")
end

net:on("Respawn", function(info: any)
	ctx.fighter:onRespawn(info)
	if info.arena == "lobby" then
		ctx.cam:setArena("lobby", info.center, StageConfig.Lobby.Blast)
		toLobby()
	else
		local st = StageConfig.get(info.stageId)
		if info.arena == "practice" and not ui.practice.on then
			ui:transition("練習部屋", 0.45)
			ui:setMode("match")
			ui:setPractice(true)
			ctx.fighter:setFrozen(false)
			ctx.fx:playBgm("battle")
			if not ui.tutorial.on then
				ui:notice("人形を攻撃してコンボを練習しよう", Art.UI.ic.dummy)
			end
		end
		ctx.cam:setArena("match", info.center, st and st.Blast or StageConfig.Lobby.Blast)
	end
end)

-- 決着リプレイ
do
	local rep = require(Controllers:WaitForChild("Replay")).new(ctx, ui)
	ctx.replay = rep
	game:GetService("RunService").Heartbeat:Connect(function()
		if ui.mode == "match" and not ui.practice.on then
			rep:record(ctx.state.fighters or {}, function(id: number)
				return ctx.cam:modelOf(id)
			end, os.clock())
		end
	end)
end
-- けっかを 出す（KO で きまった ときは さきに リプレイ）
local function withReplay(info: any, show: () -> ())
	local rep = ctx.replay
	if typeof(info) ~= "table" or info.why ~= "last" or info.quit or typeof(info.raid) == "table" or typeof(info.farm) == "table" then
		rep:clear()
		show()
		return
	end
	if ui.hud then
		ui.hud.Visible = false
	end
	if ui.touch then
		ui.touch.Enabled = false
	end
	ui:setSpectate(false)
	local done = false
	local function go()
		if not done then
			done = true
			show()
		end
	end
	if not pcall(rep.play, rep, ctx.cam.blast, go) then
		go()
	end
end

local tutorNext = false -- はじめての ストーリー1（れんしゅうの 案内つき）
net:on("MatchState", function(info: any)
	if info.state == "countdown" then
		-- 数字は さいごの 3びょう。ストーリーは その前に 編の 絵と 題名を 見せる（数字に かぶらない）
		local cdT = info.t or 3
		local n = math.max(1, math.min(3, math.floor(cdT)))
		local lead = math.max(0, cdT - n)
		ui:transition(Lang.name(tostring(info.stageName or "FIGHT")), lead > 0 and math.max(0.3, lead - 0.5) or 0.5, info.chapter)
		ui:setMode("match")
		tutorNext = info.tutor == true
		ui.matchKind = info.story and "story" or (info.raid and "raid" or (info.farm and "farm" or "vs"))
		ui:setQuit(true)
		ctx.fighter:setFrozen(true, (info.t or 3) + 0.6)
		ctx.fighter:setCenter(info.center)
		local st = StageConfig.get(info.stageId)
		ctx.cam:setArena("match", info.center, st and st.Blast or StageConfig.Lobby.Blast)
		ctx.fx:playBgm("battle")
		ui:setTimer(info.time or GameConfig.Match.Time, cdT)
		local rc = info.raid and RaidConfig.get(info.raid)
		if info.farm then
			ui.farm:setQueue({ inQueue = false })
			ui.farm:startMatch()
			ui:notice("スライムをたおしてコインを集めよう！", Art.Icon.coin)
		elseif rc then
			ui.raid:setQueue({ inQueue = false })
			ui:notice(rc.Gimmick, Art.Raid.Face[rc.Id])
		else
			ui:notice(Lang.name(tostring(info.stageName or "")), Art.UI.ic.stage)
		end
		if typeof(info.giant) == "table" then
			local mine = info.giant.id == myId
			ui:notice(mine and "あなたが巨大ミュータント！ 時間切れまで生きのこれば勝ち" or Lang.f("%sが巨大ミュータント！ 3人で力を合わせてHPを0にしよう", tostring(info.giant.name)), Art.UI.ic.vs)
		elseif info.twist then
			local tw = require(Shared.Config.TwistConfig).get(info.twist)
			ui:notice(tw and Lang.f("今日のルール：%s　%s", Lang.t(tw.Name), Lang.t(tw.Desc)) or "", Art.UI.ic.star)
		elseif info.teams then
			ui:notice("2対2！ 味方には攻撃が当たらないよ", Art.UI.ic.vs)
		end
		if (tonumber(info.diff) or 1) > 1 then
			local d = DiffConfig.get(info.diff)
			ui:notice(Lang.f("むずかしさ：%s", Lang.t(d.Name)), Art.UI.ic.warn)
		end
		task.spawn(function()
			if lead > 0 then
				task.wait(lead)
			end
			for i = n, 1, -1 do
				ui:bigText(tostring(i), nil, 0.9)
				ctx.fx:play("countdown")
				task.wait(1)
			end
		end)
	elseif info.state == "fight" then
		ctx.fighter:setFrozen(false)
		ui:bigText("FIGHT!", Color3.fromRGB(120, 255, 90), 0.9)
		ctx.fx:play("countdown", 1.5)
		ui:setTimer(info.time or GameConfig.Match.Time)
		-- はじめての 試合だけ、大事な ことを 順に 出す
		local prof = ctx.state.profile
		local played = prof and typeof(prof.Stats) == "table" and tonumber(prof.Stats.Matches) or 0
		if tutorNext then
			tutorNext = false
			ui.tutorial:startFight()
		elseif played < 2 and not info.raid and not ui.farm.counter.Visible then
			local hints = {
				{ 2, TOUCH and "攻撃ボタンで当てて、相手の%をためよう！" or "J（左クリック）で当てて、相手の%をためよう！" },
				{ 9, "%が高い相手ほど、遠くへふっとぶ！" },
				{ 16, "ステージの外へふっとばせばKO！ 落ちたら空中ジャンプで戻ろう" },
			}
			for _, h in hints do
				task.delay(h[1], function()
					if ui.mode == "match" then
						ui:notice(h[2], Art.Icon.attack)
					end
				end)
			end
		end
	elseif info.state == "out" then
		ui:bigText(info.rank and Lang.f("OUT…  %s位", tostring(info.rank)) or "OUT…", Color3.fromRGB(200, 200, 220), 1.5)
		if info.spectate then
			task.delay(1.2, function()
				if ui.mode == "match" then
					ui:setSpectate(true)
				end
			end)
		end
	elseif info.state == "results" then
		ui:setSpectate(false)
		ui:setQuit(false)
		-- リザルトの あいだは その場で まつ
		ctx.fighter:setFrozen(true, (tonumber(info.t) or GameConfig.Match.ResultsTime) + 3)
	elseif info.state == "lobby" then
		ctx.fighter:setFrozen(false)
		ui.results.Visible = false
		toLobby()
	end
end)

net:on("Rooms", function(list: any)
	ui:setRooms(list)
end)

net:on("RoomInvited", function(info: any)
	if typeof(info) == "table" and typeof(info.roomId) == "number" then
		ctx.fx:play("countdown", 1.3)
		ui:showInvite(info)
	end
end)

net:on("MyRoom", function(info: any)
	ui:setMyRoom(info)
end)

-- 管理者：メニューの ボタン・拡声器（画面の おび ＋ チャット）・イベントの 見た目
do
	local AdminFX = require(Controllers:WaitForChild("AdminFX"))
	local TextChatService = game:GetService("TextChatService")
	local function mine()
		ui.adminBtn.Visible = player:GetAttribute("HA_Admin") == true
	end
	player:GetAttributeChangedSignal("HA_Admin"):Connect(mine)
	mine()
	net:on("AdminSay", function(info: any)
		if typeof(info) ~= "table" then
			return
		end
		ui.admin:say(info)
		pcall(function()
			local function esc(s: any): string
				return (string.gsub(tostring(s), "[&<>\"']", { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&apos;" }))
			end
			local ch = TextChatService:WaitForChild("TextChannels", 5):WaitForChild("RBXGeneral", 5)
			ch:DisplaySystemMessage(('<font color="#FFD66E"><b>[ADMIN] %s</b></font>  %s'):format(esc(info.n), esc(info.m)))
		end)
	end)
	net:on("Drops", function(list: any)
		AdminFX.drops(list, function(n: string)
			ctx.fx:play(n, 1, 0.8)
		end)
	end)
	net:on("DropGot", function(list: any)
		if AdminFX.got(list, player.UserId) > 0 then
			ctx.fx:play("coin", 1.25, 0.7)
		end
	end)
	net:on("AdminFire", function()
		AdminFX.fireworks(function(n: string, p: number, v: number)
			ctx.fx:play(n, p, v)
		end)
	end)
	-- 雨や 巨大化の のこり時間・つぎの 雨まで
	local rain = require(Controllers:WaitForChild("RainUI")).new(ui)
	ui.rain = rain
	task.spawn(function()
		while true do
			rain:step()
			task.wait(0.2)
		end
	end)
	-- クラブタイム：光・曲・みんなの ダンス（ロビーに いる あいだだけ）
	local ClubFX = require(Controllers:WaitForChild("ClubFX"))
	local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
	local function inLobby(char: any): boolean
		local r = char and char:FindFirstChild("HumanoidRootPart")
		local d = r and r.Position - StageConfig.LobbyCenter
		return d and math.abs(d.X) < 170 and d.Y > -50 and d.Y < 110 and math.abs(d.Z) < 60
	end
	local scan = 0
	game:GetService("RunService").Heartbeat:Connect(function()
		if ClubFX.left() <= 0 and not ClubFX.on() then
			return
		end
		local snd = ctx.fx.bgm
		local on = ClubFX.step(inLobby(player.Character), snd and snd.IsPlaying and snd.PlaybackLoudness / 350 or nil)
		ctx.fx:party(on)
		if on and os.clock() - scan < 0.4 then
			return
		end
		scan = os.clock()
		local list: { [Model]: number } = {}
		if on then
			for _, plr in Players:GetPlayers() do
				if inLobby(plr.Character) then
					list[plr.Character :: Model] = plr.UserId % 5
				end
			end
			for i, c in game:GetService("CollectionService"):GetTagged(Mutation.WORN) do
				if c:IsA("Model") and not list[c] and c:IsDescendantOf(workspace) and inLobby(c) then
					list[c] = i % 5
				end
			end
		end
		Pose.dance(list, ClubFX.beat)
	end)
	-- 管理者の 発言には チャットでも しるし
	pcall(function()
		TextChatService.OnIncomingMessage = function(m: any)
			local who = m.TextSource and Players:GetPlayerByUserId(m.TextSource.UserId)
			if who and who:GetAttribute("HA_Admin") == true then
				local pr = Instance.new("TextChatMessageProperties")
				pr.PrefixText = '<font color="#FFD66E"><b>[ADMIN]</b></font> ' .. m.PrefixText
				return pr
			end
			return nil
		end
	end)
end
net:on("WeekResult", function(r: any)
	ui.week:push(r)
end)
task.spawn(function()
	while true do
		task.wait(1)
		ui.week:tick()
	end
end)
net:on("Results", function(info: any)
	ctx.fx:playBgm("results")
	for _, w in typeof(info) == "table" and typeof(info.rows) == "table" and info.rows or {} do
		if typeof(w) == "table" and w.rank == 1 and w.id then
			ctx.pet.act(ctx.cam:modelOf(w.id), "win")
		end
	end
	withReplay(info, function()
		if typeof(info) == "table" and typeof(info.story) == "table" then
			-- ストーリーは 専用の けっか画面を すぐ 出す
			ui:storyResult(info.story, info)
		else
			ui:showResults(info)
		end
	end)
	task.delay(GameConfig.Match.ResultsTime, function()
		if ui.mode == "lobby" then
			ctx.fx:playBgm("lobby")
		end
	end)
end)

local dbgLabel: TextLabel? = nil
net:on("Dbg", function(text: any)
	if not dbgLabel then
		local sg = Instance.new("ScreenGui")
		sg.Name = "HeroDbg"
		sg.DisplayOrder = 50
		sg.ResetOnSpawn = false
		sg.Parent = player:WaitForChild("PlayerGui")
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(0.7, 0, 0, 34)
		t.Position = UDim2.new(0.15, 0, 0, 44)
		t.BackgroundColor3 = Color3.new(0, 0, 0)
		t.BackgroundTransparency = 0.35
		t.TextColor3 = Color3.new(1, 1, 0.6)
		t.TextScaled = true
		t.Font = Enum.Font.Code
		t.Parent = sg
		dbgLabel = t
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local cli = root and ("%.1f,%.1f,%.1f"):format(root.Position.X, root.Position.Y, root.Position.Z) or "nil"
	;(dbgLabel :: TextLabel).Text = tostring(text) .. " | cli=" .. cli .. " job=" .. tostring(ctx.state.job)
end)

net:on("Notice", function(text: any)
	if typeof(text) == "string" then
		ui:notice(text)
	elseif typeof(text) == "table" and typeof(text.fmt) == "string" then
		-- 名前などが 入る 文（プレイヤーの 言語で）
		local args = typeof(text.args) == "table" and text.args or {}
		if text.tr and args[text.tr] then -- 品の 名前も その 人の ことばで
			args[text.tr] = Lang.t(args[text.tr])
		end
		local ok, s = pcall(Lang.f, text.fmt, table.unpack(args))
		ui:notice(ok and s or text.fmt, text.icon == "dia" and Art.Dia.one or text.icon == "coin" and Art.Icon.coin or Art.UI.ic.gift)
	elseif typeof(text) == "table" and typeof(text.text) == "string" then
		ui:notice(text.text)
	end
end)

----------------------------------------------------------------- じぶんの 目印
-- 頭の上の「▼ YOU」と、からだの まわりの 光る ふち
local function markSelf(char: Model)
	local head = char:WaitForChild("Head", 10) :: BasePart?
	if not head or not char.Parent then
		return
	end
	local old = char:FindFirstChild("HA_SelfMark")
	if old then
		old:Destroy()
	end
	local hl = Instance.new("Highlight")
	hl.Name = "HA_SelfMark"
	hl.FillTransparency = 1
	hl.OutlineColor = Color3.fromRGB(255, 230, 40)
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Adornee = char
	hl.Parent = char
	local bb = Instance.new("BillboardGui")
	bb.Name = "HA_SelfTag"
	bb.Size = UDim2.fromOffset(90, 62)
	bb.StudsOffsetWorldSpace = Vector3.new(0, Gear.headY(char) + 3.6, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Adornee = char:FindFirstChild("HumanoidRootPart") or head -- 宙がえりで まわらない
	bb.Parent = hl
	local function txt(text: string, font: Enum.Font, size: UDim2, pos: UDim2)
		local t = Instance.new("TextLabel")
		t.Size = size
		t.Position = pos
		t.BackgroundTransparency = 1
		t.Font = font
		t.TextScaled = true
		t.Text = text
		t.TextColor3 = Color3.fromRGB(255, 230, 40)
		t.Parent = bb
		local st = Instance.new("UIStroke")
		st.Thickness = 3
		st.Color = Color3.fromRGB(20, 10, 30)
		st.Parent = t
	end
	txt("YOU", Enum.Font.Bangers, UDim2.fromScale(1, 0.55), UDim2.fromScale(0, 0))
	txt("▼", Enum.Font.GothamBlack, UDim2.fromScale(1, 0.5), UDim2.fromScale(0, 0.48))
	-- ふわふわ うごかす
	task.spawn(function()
		while bb.Parent do
			local k = math.sin(os.clock() * 5)
			-- 管理者・王冠の しるしが あれば その 上に
			local y = 3.6
			for _, n in { "HA_Admin", "HA_Crown" } do
				local g = head:FindFirstChild(n) :: any
				local up = g and g:GetAttribute("Up")
				if up then
					y = math.max(y, up + 1.5)
				end
			end
			bb.StudsOffsetWorldSpace = Vector3.new(0, Gear.headY(char) + y + k * 0.25, 0)
			task.wait()
		end
	end)
end
player.CharacterAdded:Connect(function(c)
	task.spawn(markSelf, c)
end)
-- 名前の 上の しるし：変身で 背が かわったら 高さを なおす
task.spawn(function()
	while true do
		task.wait(0.3)
		for _, p in Players:GetPlayers() do
			if p.Character then
				Gear.place(p.Character)
			end
		end
	end
end)
if player.Character then
	task.spawn(markSelf, player.Character)
end

----------------------------------------------------------------- はじめ
Mutation.watch()
task.spawn(ArtLoad.run)
Pose.watchIdle()
ctx.fx:playBgm("lobby")
ctx.cam:setArena("lobby", StageConfig.LobbyCenter, StageConfig.Lobby.Blast)
ctx.fighter:setCenter(StageConfig.LobbyCenter)
-- トップメニュー（src/first/Loading）と つなぐ：設定・はじめる・オープニング
--  HA_Music／HA_Shake … 設定の いま（メニューから かえられる）  HA_Go … ゲームへ すすむ  HA_Replay … オープニングを もう一度
local function applyTop()
	local prof = ctx.state.profile
	local s = prof and prof.Settings
	if not s then
		return
	end
	local mu, sh = player:GetAttribute("HA_Music"), player:GetAttribute("HA_Shake")
	if mu ~= nil and mu ~= (s.Music ~= false) then
		s.Music = mu
		ctx:setMusic(mu)
	end
	if sh ~= nil and sh ~= (s.Shake ~= false) then
		s.Shake = sh
		ctx:setShake(sh)
	end
	local c3 = player:GetAttribute("HA_Cam3D")
	if c3 ~= nil and c3 ~= (s.Cam3D == true) then
		s.Cam3D = c3
		ctx:setCam3D(c3)
	end
end
local function topGo()
	if player:GetAttribute("HA_Go") ~= true then
		return
	end
	local prof = ctx.state.profile
	local first = prof ~= nil and prof.Guide == 0
	if prof == nil or (not first and prof.Intro ~= false and not player:GetAttribute("HA_Replay")) then
		ui:introTitle()
		ui.guide.live = true
		ui.guide:refresh()
		return
	end
	if first then
		ui.guide.shown, ui.guide.last = 1, 1 -- 1ばん目は この まま はじまるので まどは 出さない
	end
	ui.intro:play(function(job: string)
		ui.guide.live = true
		if prof then
			prof.Intro = true
		end
		net:invoke("IntroDone")
		if not first then
			ui.guide:refresh()
			return
		end
		-- キャラが まだ 出て いない ときは すこし まって やりなおす
		for _ = 1, 10 do
			local res = net:invoke("GuideStart", job)
			if res.ok then
				applyProfile(res.profile)
			end
			res = net:invoke("StoryStart", job, 1, 1)
			if res.ok then
				applyProfile(res.profile)
				return
			end
			task.wait(0.8)
		end
		ui.guide:refresh()
	end)
end
local function topReady(prof: any)
	local s = prof.Settings or {}
	-- メニューで もう かえて いたら そちらを のこす
	if player:GetAttribute("HA_Music") == nil then
		player:SetAttribute("HA_Music", s.Music ~= false)
	end
	if player:GetAttribute("HA_Cam3D") == nil then
		player:SetAttribute("HA_Cam3D", s.Cam3D == true)
	end
	if player:GetAttribute("HA_Shake") == nil then
		player:SetAttribute("HA_Shake", s.Shake ~= false)
	end
	applyTop()
	player:GetAttributeChangedSignal("HA_Music"):Connect(applyTop)
	player:GetAttributeChangedSignal("HA_Shake"):Connect(applyTop)
	player:GetAttributeChangedSignal("HA_Cam3D"):Connect(applyTop)
	player:GetAttributeChangedSignal("HA_Go"):Connect(topGo)
	topGo()
end
task.spawn(function()
	for _ = 1, 25 do
		local res = net:invoke("GetProfile")
		if res.ok then
			applyProfile(res.profile)
			ctx:refreshRooms()
			topReady(res.profile)
			player:SetAttribute("HA_Ready", true)
			return
		end
		task.wait(0.4)
	end
	player:SetAttribute("HA_Ready", true)
end)

task.delay(4, function()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	pcall(function()
		clientNet:send("ClientLog", ("READY job=%s pos=%s touch=%s"):format(tostring(ctx.state.job), root and tostring(root.Position) or "nil", tostring(game:GetService("UserInputService").TouchEnabled)))
	end)
end)

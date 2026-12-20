-- レザーファクトリー サーバー：世界を 作り、各係（狩り・工房・お店・保存）を つなぐ
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Shared = RS:WaitForChild("Shared")
local Cfg = require(Shared:WaitForChild("GameConfig"))
local R = require(Shared:WaitForChild("Remotes"))
local D = require(script:WaitForChild("DataManager"))
local W = require(script:WaitForChild("SetupWorld"))
local Hunt = require(script:WaitForChild("HuntingService"))
local Factory = require(script:WaitForChild("FactoryService"))
local Shop = require(script:WaitForChild("ShopService"))

local world = W.buildWorld()
W.buildDexModels()
local plots = {} -- [plr] = 工房
local slots = {} -- [番号] = plr
local dirty = {}

local ctx = { D = D, R = R, W = W, world = world, plots = plots }
ctx.Hunt = Hunt
ctx.Factory = Factory
ctx.Shop = Shop

function ctx.notify(plr)
	dirty[plr] = true
end
function ctx.toast(plr, text, kind)
	if plr and plr.Parent then
		R.Msg:FireClient(plr, { t = "toast", s = text, k = kind or "info" })
	end
end
function ctx.toastAll(text, kind)
	R.Msg:FireAllClients({ t = "toast", s = text, k = kind or "info", all = true })
end

Hunt.init(ctx)
Factory.init(ctx)
Shop.init(ctx)
R.Req.OnServerEvent:Connect(Shop.onReq)

-- 状態を 画面へ（変わったときだけ、0.2秒に 1回まで）
local function sendState(plr)
	local prof = D.get(plr)
	if not prof then
		return
	end
	local plot = plots[plr]
	R.Msg:FireClient(plr, {
		t = "state",
		money = prof.Money,
		earned = prof.Earned,
		made = prof.Made,
		likes = prof.Likes,
		cash = prof.Cash,
		inv = prof.Inventory,
		up = prof.Upgrades,
		dye = prof.DyeSel,
		prod = prof.ProdSel,
		slot = plot and plot.slot or 0,
		busy = Factory.summary(plr),
		disp = prof.ShopDisplay,
		guns = prof.Guns,
		gun = prof.Gun,
		reb = prof.Rebirth,
		dex = prof.Dex,
		dexm = prof.DexM,
		pdex = prof.PDex,
		pbest = prof.PBest,
	})
	local ls = plr:FindFirstChild("leaderstats")
	if ls then
		ls["お金"].Value = prof.Money
		ls["作った数"].Value = prof.Made
		ls["再生"].Value = prof.Rebirth
	end
end

task.spawn(function()
	while true do
		task.wait(0.2)
		for plr in dirty do
			dirty[plr] = nil
			sendState(plr)
		end
	end
end)
-- 工程の 進みも ときどき 送る（待ち数の 表示用）
task.spawn(function()
	while true do
		task.wait(1)
		for plr in plots do
			dirty[plr] = true
		end
	end
end)

local function toPlot(plr, char)
	local plot = plots[plr]
	local hum = char:WaitForChild("Humanoid", 10)
	if hum then
		hum.WalkSpeed = Cfg.WALK
	end
	local hrp = char:WaitForChild("HumanoidRootPart", 10)
	if plot and hrp then
		task.wait(0.15)
		char:PivotTo(plot.spawnCF)
	end
end

local function onJoin(plr)
	local prof = D.load(plr)
	if not plr.Parent then
		D.drop(plr)
		return
	end
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local m = Instance.new("IntValue")
	m.Name = "お金"
	m.Value = prof.Money
	m.Parent = ls
	local mk = Instance.new("IntValue")
	mk.Name = "作った数"
	mk.Value = prof.Made
	mk.Parent = ls
	local rb = Instance.new("IntValue")
	rb.Name = "再生"
	rb.Value = prof.Rebirth
	rb.Parent = ls
	ls.Parent = plr

	-- 空いている 工房を わりあてる
	local slot = nil
	for i = 1, Cfg.SLOTS do
		if not slots[i] then
			slot = i
			break
		end
	end
	if slot then
		slots[slot] = plr
		local plot = W.buildPlot(world.plots, slot, plr.DisplayName, plr.UserId)
		plots[plr] = plot
		W.applyLevels(plot, prof.Upgrades)
		plot.model:SetAttribute("Rebirth", prof.Rebirth)
		Factory.join(plr)
		Shop.bindPlot(plr, plot)
		Shop.restore(plr)
	else
		ctx.toast(plr, "工房が いっぱい…！ 森で 狩りと 大口注文は できるよ", "info")
	end

	plr.CharacterAdded:Connect(function(char)
		Hunt.giveGun(plr)
		toPlot(plr, char)
	end)
	if plr.Character then
		Hunt.giveGun(plr)
		task.spawn(toPlot, plr, plr.Character)
	end
	R.Msg:FireClient(plr, { t = "hello", first = prof.Earned == 0 })
	local o = Shop.orderState()
	if o then
		R.Msg:FireClient(plr, { t = "order", prod = o.prod, col = o.col, need = o.need, have = o.have, ends = o.ends })
	end
	dirty[plr] = true
end

local function onLeave(plr)
	Factory.flush(plr)
	Hunt.dropPlayer(plr)
	local plot = plots[plr]
	if plot then
		Shop.unbindPlot(plot)
		plots[plr] = nil
		slots[plot.slot] = nil
		plot.model:Destroy()
	end
	dirty[plr] = nil
	D.drop(plr)
end

D.beforeClose = function()
	for _, plr in Players:GetPlayers() do
		Factory.flush(plr)
	end
end

Players.PlayerAdded:Connect(onJoin)
Players.PlayerRemoving:Connect(onLeave)
for _, plr in Players:GetPlayers() do
	task.spawn(onJoin, plr)
end

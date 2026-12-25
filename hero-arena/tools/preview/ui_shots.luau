--@profile
{ Coins = 1280, OwnedAuras = { none = true, toxic = true }, Aura = "toxic", Job = "beast", OwnedJobs = { beast = true, flame = true, plant = true, rock = true, magnet = true }, Story = { beast = 3 }, Medals = 40, Diamonds = 120, Tutorial = false, Stats = { Matches = 13, Wins = 1, KOs = 7 }, Mission = { Day = 20001, Base = { Matches = 10, KOs = 4, Wins = 1 }, Got = {}, Login = 2, LoginDay = 20000 } }
--@setup
local rooms = {
	{ id = 1, state = "Empty", count = 0, max = 4, stageId = "random", stageName = "ランダム", bots = true, members = {} },
	{ id = 2, state = "Recruiting", count = 2, max = 4, stageId = "ice", stageName = "氷の城", bots = false, hostId = 2, hostName = "さくら", members = {} },
	{ id = 3, state = "InMatch", count = 4, max = 4, stageId = "mine", stageName = "クリスタル鉱山", bots = true, hostId = 3, hostName = "Ken", members = {} },
	{ id = 4, state = "Recruiting", count = 3, max = 3, stageId = "roof", stageName = "ネオン街の屋上", bots = true, hostId = 4, hostName = "Mio", members = {} },
}
local people = { { id = 5, name = "さくら", state = "free" }, { id = 6, name = "Ken", state = "match" }, { id = 7, name = "Mio", state = "room" }, { id = 8, name = "たろう", state = "here" } }
ui:setMode("lobby")
ui:setRooms(rooms)
--@lobby
ui:closeAll()
--@rooms
ui:openRooms()
--@create
ui:openCreate(1)
task.wait(0.1)
ui:_refreshCreatePeople(people)
--@invite
ui:openInvite(people)
--@invited
ui:closeAll()
ui:showInvite({ roomId = 2, index = 2, stageName = "氷の城", count = 2, max = 4, fromId = 5, fromName = "さくら" })
--@myroom
ui:closeAll()
ui:setMyRoom({ id = 1, index = 1, kind = "vs", state = "Recruiting", count = 2, max = 4, stageId = "ice", stageName = "氷の城", bots = true, hostId = 1, hostName = "Tester", members = { { id = 1, name = "Tester", ready = false, host = true }, { id = 5, name = "さくら", ready = true } }, canStart = true, allReady = true })
--@types
ui:open(ui.typeWin)
--@shop
ui:open(ui.shopWin)
--@settings
ui:open(ui.setWin)
--@story
ui:openStory()
--@storyfriend
ui:openStory()
ui:setStory({ beast = 7, plant = 2 }, {}, {})
ui:_showChapter("plant")
ui.storyTabList.CanvasPosition = Vector2.new(0, 230)
--@storytalk
local C = require(game:GetService("ReplicatedStorage").Shared.Config.StoryConfig).get("slime")
ui:talkShow("slime", nil, C.Stages[3].Lines, true)
ui:_talkNext()
--@storynew
ui:openStory()
ui.ownedJobs = { chrono = true, oni = true }
ui:setStory({ beast = 7, chrono = 6 }, {}, {})
ui:_showChapter("chrono")
ui.storyTabList.CanvasPosition = Vector2.new(0, 9999)
--@storynewtalk
local C = require(game:GetService("ReplicatedStorage").Shared.Config.StoryConfig).get("oni")
ui:talkShow("oni", nil, C.Stages[7].Lines, true)
--@storyhard
ui:openStory()
ui:setStory({ beast = 7, flame = 3 }, { beast = 2 }, {})
ui.storyDiff = 2
ui.storyDiffBar.set(2)
ui:setStory({ beast = 7, flame = 3 }, { beast = 2 }, {})
ui:_showChapter("beast")
--@kindrooms
ui:closeAll()
ui:openKindRooms("raid")
ui.kindDiff = 3
ui.kindDiffBar.set(3)
ui:_refreshKindRows()
--@phone
ui:closeAll()
ui.setMenuOpen(true)
ui.pass.btn.Parent.Visible = true
ui.pass.dot.Visible = true
ui.pass.dotText.Text = "3"
ui.gachaBadge.Visible = true
--@tut4
ui.setMenuOpen(false)
ui:showTutorial()
ui.tut.go(5)
--@tut6
ui:showTutorial()
ui.tut.go(6)
--@tut7
ui.tut.go(7)
--@tut9
ui.tut.go(9)
--@raid
ui.tutWin.Visible = false
ui.setMenuOpen(false)
ui:open(ui.raidWin)
--@farm
ui:open(ui.farmWin)
--@diamond
ctx.state.profile.Diamonds = 340
ui.diamond:refresh()
ui.diamond:open()
--@avatar
ui:closeAll()
rawset(ctx, "cam", {})
ui.avatar:open("shadow")
--@avatarask
ctx.state.profile.Diamonds = 900
ui.avatar:refresh()
ui.avatar:_action()
--@types2
ui.avatar:close()
ctx.state.profile.OwnedEvo, ctx.state.profile.EvoOn = { beast = true }, { beast = true }
ui:open(ui.typeWin)
ui:refreshEvo()
--@types3
ui:open(ui.typeWin)
ui:refreshEvo()
local sf = ui.typeWin:FindFirstChildWhichIsA("ScrollingFrame", true)
for _, c in sf:GetChildren() do
	if c:IsA("GuiObject") and c.LayoutOrder < 11 then c.Visible = false end
end
--@giftf
ui:closeAll()
rawset(ctx, "cam", {})
ctx.state.profile.Diamonds = 900
ui.avatar:open("ice")
ctx.giftList = function() return { ok = true, list = { { uid = "7", name = "Tomo_123", has = false }, { uid = "8", name = "AkiGames", has = true }, { uid = "9", name = "ミナト", has = false } } } end
ui.avatar:_friends()
--@giftb
ui.avatar.giftWin.Visible = false
--@ownrain
ui.avatar:close()
ui.diamond:open()
--@shopday
ctx.state.profile.Coins = 2144
ui:openShop()
--@shopko
ui:openShop("ko")
--@storyfoe
ui:closeAll()
ui:openStory()
ui:_selectStage(7, true)
--@storyfoe2
ui:_selectStage(4, true)
--@shop2
ui:openShop("aura")
--@farm0
local DC = require(Shared.Config.DiamondConfig)
ctx.state.profile.Daily = DC.defaultDaily()
for _ = 1, 5 do DC.use(ctx.state.profile.Daily, "farm", os.time()) end
for _ = 1, 3 do DC.use(ctx.state.profile.Daily, "raid", os.time()) end
ui.diamond:refresh()
ui:open(ui.farmWin)
--@raid0
ui:open(ui.raidWin)
--@rank
ui:open(ui.rankWin)
--@match
ui:closeAll()
ui:setMyRoom(nil)
ui:setMode("match")
ui:setFighters({ { id = 1, name = "Tester", job = "beast", pct = 48, stocks = 3, meter = 60 }, { id = 2, name = "さくら", job = "flame", pct = 112, stocks = 3, meter = 100 }, { id = 3, name = "ボルト兵", job = "volt", pct = 23, stocks = 3, meter = 10, bot = true }, { id = 4, name = "Mio", job = "slime", pct = 0, stocks = 3, meter = 0 } })
ui:setFighters({ { id = 1, name = "Tester", job = "beast", pct = 48, stocks = 3, meter = 60 }, { id = 2, name = "さくら", job = "flame", pct = 112, stocks = 1, meter = 100 }, { id = 3, name = "ボルト兵", job = "volt", pct = 23, stocks = 2, meter = 10, bot = true }, { id = 4, name = "Mio", job = "slime", pct = 0, stocks = 0, meter = 0, out = true } })
--@mvp
ui:closeAll()
ui:setMyRoom(nil)
ui:setMode("match")
ui:showResults({ myId = 1, why = "last", stageName = "研究所", mvp = 1, rows = { { rank = 1, id = 1, name = "Tester", job = "oni", kos = 3, falls = 0, coins = 55, dmg = 321, combo = 6 } } })
task.wait(1.8)
--@mastery
ui:closeAll()
ui:setMode("lobby")
ui:setMyRoom(nil)
ui.ctx.state.profile = { Mastery = { XP = { beast = 1200, flame = 210, magnet = 40 }, Title = { Job = "beast", Lv = 7 }, Color = {} } }
ui.mastery:open("beast")
--@mastypes
ui:closeAll()
ui.mastery:refresh()
ui.typeWin.Visible = true
--@pass
ui:closeAll()
ui:setMode("lobby")
ui:setMyRoom(nil)
ui.ctx.state.profile.Diamonds = 620
ui.ctx.state.profile.Pass = { Season = 1, Xp = 640, Paid = false, Got = { f1 = true, f2 = true } }
ui.pass:open()
--@passask
ui.pass:_buy()
--@passpaid
ui.ctx.state.profile.Pass = { Season = 1, Xp = 2730, Paid = true, Got = { f1 = true, f2 = true, p1 = true, p3 = true, p5 = true, p10 = true } }
ui.ctx.state.profile.Skins, ui.ctx.state.profile.SkinOn = { moon = true }, { shadow = "moon" }
ui.pass:open()
--@passhome
ui:closeAll()
ui.pass:refresh()
--@passavatar
rawset(ctx, "cam", {})
ui.avatar:open("moong")
--@passtypes
ui.avatar:close()
ui:open(ui.typeWin)
ui:refreshEvo()
--@teamroom
ui:closeAll()
ui:setMode("lobby")
ui:setMyRoom({ id = 1, state = "Recruiting", count = 3, max = 4, team = true, stageName = "氷の城", bots = true, hostId = 1, canStart = true, members = { { id = 1, name = "Tester", host = true, team = 1 }, { id = 5, name = "さくら", ready = true, team = 1 }, { id = 7, name = "Mio", ready = true, team = 2 } } })
--@teamfight
ui:closeAll()
ui:setMyRoom(nil)
ui:setMode("match")
ui:setFighters({ { id = 1, name = "Tester", job = "beast", pct = 48, stocks = 3, meter = 60, team = "red" }, { id = 2, name = "さくら", job = "flame", pct = 112, stocks = 2, meter = 100, team = "blue" }, { id = 3, name = "ボルト兵", job = "volt", pct = 23, stocks = 2, meter = 10, bot = true, team = "red" }, { id = 4, name = "Mio", job = "slime", pct = 0, stocks = 3, meter = 0, team = "blue" } })
--@teamres
ui:showResults({ myId = 1, why = "last", stageName = "氷の城", winTeam = "red", rows = { { rank = 1, team = "red", id = 1, name = "Tester", job = "beast", kos = 4, falls = 1, coins = 80, bp = 25 }, { rank = 1, team = "red", id = 3, name = "ボルト兵", job = "volt", kos = 2, falls = 2, bot = true, coins = 0 }, { rank = 2, team = "blue", id = 2, name = "さくら", job = "flame", kos = 2, falls = 3, coins = 30, bp = -5 }, { rank = 2, team = "blue", id = 4, name = "Mio", job = "slime", kos = 1, falls = 3, coins = 25, bp = -8 } } })
--@power
ui:closeAll()
ui:setMyRoom(nil)
ui:setMode("match")
ui:setFighters({ { id = 1, name = "Tester", job = "beast", pct = 48, stocks = 3, meter = 0, power = 24.6 }, { id = 2, name = "さくら", job = "flame", pct = 112, stocks = 2, meter = 100 } })
--@powerfarm
ui:closeAll()
ui:setMyRoom(nil)
ui:setMode("match")
ui.farm:startMatch()
ui:setFighters({ { id = 1, name = "Tester", job = "slime", pct = 0, meter = 60, power = 10 } })
--@powerraid
ui:setMode("lobby")
ui:setMode("match")
ui.raid.bar.Visible = true
ui:setFighters({ { id = 1, name = "Tester", job = "slime", pct = 0, stocks = 3, meter = 60, power = 10 } })
ui.raid.bar.Visible = true
ui:_tickPower()
--@practice
ui:closeAll()
ui:setMode("lobby")
ui:setMode("match")
ui:setPractice(true)
ui.practice:hit(8) ui.practice:hit(9) ui.practice:hit(12)
ui:setFighters({ { id = 1, name = "Tester", job = "beast", pct = 0, stocks = 3, meter = 100 }, { id = -5, name = "練習人形", job = "rock", pct = 50, stocks = 3, meter = 0, bot = true, dummy = true, owner = 1 }, { id = 2, name = "さくら", job = "flame", pct = 31, stocks = 3, meter = 100 } })
--@tutorial
ui:setMode("lobby")
ui.tutorial.pending = true
ui:setMode("match")
ui:setPractice(true)
ui.tutorial.step = 4
ui.tutorial:_show()
--@emote
ui:setMode("lobby")
ui:setMode("match")
ui:closeAll()
--@daily
ui:refreshQuests()
ui.daily:open()
--@quests
ui:closeAll()
ui.setQuestOpen(true)
ui:refreshQuests()
--@gachalab
ui:closeAll()
ctx.state.profile.Gacha = { Pity = 23, Pulls = 40, FreeDay = 4, FirstTen = true, Owned = { j_oni = 1, b_gear = 1, d_koban = 1 }, Equip = { back = "b_gear" }, Metal = {}, Hist = {}, Rift = { Pity = 12, FirstTen = false } }
ctx.state.profile.GachaDay = 5
ui:openGacha("galaxy")
--@gacharift
ui.gacha:setBanner("rift")
--@gacharift2
ui.gacha:setPick(2)
--@gachaodds
ui.gacha:openSub("odds")
--@gachacoll
ui.gacha:openSub("coll")
--@shopnum
ui:closeAll()
ctx.state.profile.OwnedNumbers = { classic = true, clock = true, brush = true, koban = true }
ctx.state.profile.Number = "clock"
ctx.state.profile.OwnedAuras = { none = true, chrono = true, oni = true }
ui:openShop()
for _, d in ui.shopWin:GetDescendants() do if d:IsA("ScrollingFrame") then d.CanvasPosition = Vector2.new(0, 420) end end
--@storymoon
ui:openStory()
ui:setStory({ beast = 7, moon = 2 }, {}, {})
ui:_showChapter("moon")
--@storymoontalk
local C = require(game:GetService("ReplicatedStorage").Shared.Config.StoryConfig).get("moon")
ui:talkShow("moon", nil, C.Stages[5].Lines, true)
ui:_talkNext()
--@createmoon
ui:open(ui.createWin)
--@createteam
ui:open(ui.createWin)
ui.createOpt.mode = "team"
for _, fn in ui.createRefresh do fn() end
--@creategiant
ui:open(ui.createWin)
ui.createOpt.mode = "giant"
for _, fn in ui.createRefresh do fn() end
--@giantbar
ui:setMode("match")
ui:setFighters({ { id = 5, name = "さくら", job = "flame", pct = 0, meter = 40, kos = 1, team = "red", hp = 430, maxHp = 720 }, { id = 1, name = "Tester", job = "beast", pct = 42, meter = 60, stocks = 2, kos = 0, team = "blue" }, { id = 6, name = "Ken", job = "volt", pct = 88, meter = 20, stocks = 1, kos = 0, team = "blue" }, { id = -2, name = "ノヴァ", job = "ice", pct = 13, meter = 10, stocks = 2, kos = 0, team = "blue", bot = true } })
--@reswin
ui:storyResult({ chapter = "moon", stage = 5, won = true, first = true, diamonds = 17, pass = 60, stars = 2, kos = 4, falls = 1, combo = 9, time = 102, job = "shadow" })
task.wait(4)
--@reslose
ui:storyResult({ chapter = "beast", stage = 4, won = false, stars = 0, kos = 2, falls = 3, combo = 5, time = 64, job = "beast" })
task.wait(4)
--@resvs
ui:showResults({ myId = 1, why = "last", stageName = "氷の城", rows = { { rank = 1, id = 1, name = "Tester", job = "flame", kos = 4, falls = 1, coins = 80, bp = 25, combo = 12 }, { rank = 2, id = -3, name = "ボルト兵", job = "volt", kos = 2, falls = 2, bot = true }, { rank = 3, id = 2, name = "さくら", job = "ice", kos = 2, falls = 3, coins = 30, bp = -5 }, { rank = 4, id = 4, name = "Mio", job = "slime", kos = 1, falls = 3, coins = 25, bp = -8 } } })
task.wait(4)
--@resraid
ui:showResults({ rows = { { rank = 1, id = 1, name = "Tester", job = "beast", kos = 0, falls = 0, coins = 360, dmg = 420 }, { rank = 2, id = -2, name = "NPC", job = "flame", kos = 0, falls = 1, bot = true, dmg = 200 } }, why = "boss", myId = 1, raid = { boss = "gigarock", won = true, hp = 0, maxHp = 750, me = { rank = "S", medals = 16, first = true } } })
task.wait(4)
--@reswing
ui:storyResult({ chapter = "moon", stage = 5, won = true, first = true, diamonds = 17, stars = 3, kos = 4, falls = 0, combo = 9, time = 102, job = "shadow" })
task.wait(0.1)
--@homebtn
ui:setMode("lobby")
ui.pass.dot.Visible = true
ui.pass.dotText.Text = "1"
ui.phoneDot.Visible = true
--@resanim0
ui:setMode("match")
local bgx = Instance.new("ImageLabel")
bgx.Size, bgx.ZIndex, bgx.ScaleType = UDim2.fromScale(1, 1), 0, Enum.ScaleType.Crop
bgx.Image = require(Shared.Art).Bg.moon
bgx.Parent = ui.results.Parent
for i = 0, 47, 4 do
	math.randomseed(7)
	ui:storyResult({ chapter = "moon", stage = 5, won = true, first = true, diamonds = 17, pass = 60, stars = 3, kos = 4, falls = 0, combo = 9, time = 102, job = "shadow" })
	ui.res.pic.Image = require(Shared.Art).Story.x or ui.res.pic.Image
	_G.SW = 0.03 + i * 0.075
	shot(("an%02d"):format(i))
end
_G.SW = nil
--@resanim1
ui:setMode("match")
local bgx = Instance.new("ImageLabel")
bgx.Size, bgx.ZIndex, bgx.ScaleType = UDim2.fromScale(1, 1), 0, Enum.ScaleType.Crop
bgx.Image = require(Shared.Art).Bg.moon
bgx.Parent = ui.results.Parent
for i = 1, 47, 4 do
	math.randomseed(7)
	ui:storyResult({ chapter = "moon", stage = 5, won = true, first = true, diamonds = 17, pass = 60, stars = 3, kos = 4, falls = 0, combo = 9, time = 102, job = "shadow" })
	ui.res.pic.Image = require(Shared.Art).Story.x or ui.res.pic.Image
	_G.SW = 0.03 + i * 0.075
	shot(("an%02d"):format(i))
end
_G.SW = nil
--@resanim2
ui:setMode("match")
local bgx = Instance.new("ImageLabel")
bgx.Size, bgx.ZIndex, bgx.ScaleType = UDim2.fromScale(1, 1), 0, Enum.ScaleType.Crop
bgx.Image = require(Shared.Art).Bg.moon
bgx.Parent = ui.results.Parent
for i = 2, 47, 4 do
	math.randomseed(7)
	ui:storyResult({ chapter = "moon", stage = 5, won = true, first = true, diamonds = 17, pass = 60, stars = 3, kos = 4, falls = 0, combo = 9, time = 102, job = "shadow" })
	ui.res.pic.Image = require(Shared.Art).Story.x or ui.res.pic.Image
	_G.SW = 0.03 + i * 0.075
	shot(("an%02d"):format(i))
end
_G.SW = nil
--@resanim3
ui:setMode("match")
local bgx = Instance.new("ImageLabel")
bgx.Size, bgx.ZIndex, bgx.ScaleType = UDim2.fromScale(1, 1), 0, Enum.ScaleType.Crop
bgx.Image = require(Shared.Art).Bg.moon
bgx.Parent = ui.results.Parent
for i = 3, 47, 4 do
	math.randomseed(7)
	ui:storyResult({ chapter = "moon", stage = 5, won = true, first = true, diamonds = 17, pass = 60, stars = 3, kos = 4, falls = 0, combo = 9, time = 102, job = "shadow" })
	ui.res.pic.Image = require(Shared.Art).Story.x or ui.res.pic.Image
	_G.SW = 0.03 + i * 0.075
	shot(("an%02d"):format(i))
end
_G.SW = nil
--@stars
ui.ctx.state.profile.Stars = { beast1 = "3210000" }
ui:setStory({ beast = 3 }, {}, {})
ui.storyChapter = "beast"
ui:openStory()
--@guidechip
ui.ctx.state.profile.Guide, ui.ctx.state.profile.GuideJob = 3, "flame"
ui.guide.live, ui.guide.shown = true, 3
ui.guide:refresh()
ui.setQuestOpen(false)
--@guide2
ui.ctx.state.profile.Guide = 2
ui.guide:open(true)
--@guide2b
ui.guide:open()
--@guide4
ui.guide.last = 3
ui.ctx.state.profile.Guide = 4
ui.guide:open(true)
--@guide8
ui.guide.last = 7
ui.ctx.state.profile.Guide = 8
ui.guide:open(true)
--@introa
task.spawn(function() ui.intro:play(function() end) end)
_G.SW = 3.2
--@introdoc
_G.SW = 5
--@intropick
_G.SW = 0.8
ui.intro.skipping = true
task.wait(1)
--@introbrk
ui.intro.chosen = "flame"
_G.SW = 2.6
--@introrun
ui.intro.skipping = false
_G.SW = 5
--@topmenu
task.spawn(function() __req("Loading") end)
task.wait(1)
local g = __PG:FindFirstChild("HA_Loading")
local fr = Instance.new("Frame")
fr.Size, fr.BackgroundTransparency = UDim2.fromOffset(W, H), 1
for _, c in g:GetChildren() do c.Parent = fr end
fr.Parent = g
canvases[fr] = g
_G.SW = 1.5
--@topset
local m = canvases
for f, g in canvases do
	if g.Name == "HA_Loading" then
		for _, d in f:GetDescendants() do
			if d:IsA("TextLabel") and d.Text == "もどる" then
				local set = d.Parent.Parent
				set.Visible = true
				for _, h in set.Parent:GetChildren() do if h ~= set and h:FindFirstChildWhichIsA("ImageButton") then h.Visible = false end end
			end
		end
	end
end
--@fightcard
ui:setMode("match")
ui.tutorial:startFight()
ui.tutorial.step = 5
ui.tutorial:_show()
--@typesevo
ui.ctx.state.profile = ui.ctx.state.profile or {}
do
	local p = ui.ctx.state.profile
	p.OwnedEvo, p.EvoOn, p.Skins, p.SkinOn = {}, {}, {}, {}
	for _, j in { "beast", "flame", "magnet", "plant", "rock", "ice", "volt", "slime", "wind", "galaxy", "shadow", "chrono", "oni" } do p.OwnedEvo[j] = true; p.EvoOn[j] = true end
end
ui:refreshEvo()
ui:open(ui.typeWin)
--@typesevo2
ui:open(ui.typeWin)
local sf = ui.typeWin:FindFirstChildWhichIsA("ScrollingFrame", true)
sf.CanvasPosition = Vector2.new(700, 0)
--@typesevo3
ui:open(ui.typeWin)
ui.typeWin:FindFirstChildWhichIsA("ScrollingFrame", true).CanvasPosition = Vector2.new(1500, 0)
--@typesevo4
ui:open(ui.typeWin)
ui.typeWin:FindFirstChildWhichIsA("ScrollingFrame", true).CanvasPosition = Vector2.new(1700, 0)
--@evchips
ui:setMode("lobby")
ui.pass.btn.Visible = true
ui.event.test = true
ui.event.now = function() return DateTime.fromUniversalTime(2027, 1, 2, 1).UnixTimestamp end
ui.event:tick()
--@evwin
ui.ctx.state.profile.NewYear = { Y = 2027, Got = { ["1"] = true } }
ui.event:open()
--@evsoon
ui:closeAll()
ui.event.test = false
ui.event.now = function() return DateTime.fromUniversalTime(2026, 12, 26, 1).UnixTimestamp end
ui.event:tick()
--@resraid4
ui:showResults({ rows = { { rank = 1, id = -1, name = "カイ", job = "chrono", kos = 0, falls = 0, dmg = 159, bot = true }, { rank = 2, id = 1, name = "misochan99", job = "chrono", kos = 0, falls = 0, coins = 0, dmg = 156 }, { rank = 3, id = -2, name = "ゼータ", job = "shadow", kos = 0, falls = 1, bot = true, dmg = 153 }, { rank = 4, id = -3, name = "ノヴァ", job = "oni", kos = 0, falls = 1, bot = true, dmg = 132 } }, why = "boss", myId = 1, raid = { boss = "nullmecha", won = true, hp = 0, maxHp = 750, me = { rank = "A", medals = 0, none = true } } })
task.wait(4)
--@week
ui:closeAll()
ui:setMode("lobby")
ui:open(ui.rankWin)
ui.week:fill({ pts = 164, games = 3, place = 2, people = 4, ends = 86400 * 4, top = { { place = 1, id = 5, name = "さくら", bp = 238 }, { place = 2, id = 1, name = "Tester", bp = 164 }, { place = 3, id = 7, name = "Mio", bp = 90 }, { place = 4, id = 8, name = "Leo", bp = 32 } } })
--@clan
ui:openRanking() task.wait(.3)
ui.week:tab(2)
ui.week.clan:fill({ mine = { id = "K7PXR2", name = "夜明けの牙", emb = "beast", col = 4, n = 5, pts = 612, place = 2, owner = 1, members = { { id = 1, name = "Tester", pts = 240 }, { id = 5, name = "さくら", pts = 198 }, { id = 7, name = "Mio", pts = 104 }, { id = 8, name = "Leo", pts = 70 } } }, games = 3, ends = 86400 * 4, top = {} })
--@clanfind
ui:openRanking() task.wait(.3)
ui.week:tab(2)
ui.week.clan:fill({ near = { { id = "K7PXR2", name = "夜明けの牙", emb = "beast", col = 4, n = 5, pts = 612, place = 2 } }, top = { { id = "AAAAA2", name = "Dragon Fist", emb = "flame", col = 1, n = 20, pts = 1480, place = 1 }, { id = "AAAAA3", name = "ぷるぷる団", emb = "slime", col = 3, n = 9, pts = 233, place = 3 } }, games = 0, ends = 1000 })
--@clanmake
ui:openRanking() task.wait(.3)
ui.week:tab(2)
ui.week.clan:fill({ top = {}, near = {} })
ui.week.clan:_show("make")
ui.week.clan.nameBox.Text = "夜明けの牙"
--@twist
ui.createOpt.mode = "twist"
for _, fn in ui.createRefresh do fn() end
ui:closeAll() ui:open(ui.createWin)
--@weekres
ui:closeAll()
ui:setMode("lobby")
ui.week:showResult({ place = 1, pts = 330, games = 14, dia = 150, coins = 300, half = true, crown = true })
--@tags
ui:closeAll()
local rig = Instance.new("Model")
local h = Instance.new("Part"); h.Name = "Head"; h.Parent = rig
require(Shared.Gear).apply(rig, { admin = "1", crown = "1" })
for i, n in { "HA_Admin", "HA_Crown" } do
	local bb = h:FindFirstChild(n) :: any
	local f = Instance.new("Frame")
	f.BackgroundTransparency, f.ZIndex = 1, 90
	f.Size = UDim2.fromOffset(bb.Size.X.Scale * 60, bb.Size.Y.Scale * 60)
	f.Position = UDim2.fromOffset(320, i == 1 and 260 or 165)
	f.Parent = ui.gui:FindFirstChild("Canvas") or ui.gui
	for _, c in bb:GetChildren() do c.ZIndex = 91; for _, d in c:GetDescendants() do if d:IsA("GuiObject") then d.ZIndex = 92 end end; c.Parent = f end
end
--@admin
ui:closeAll()
ui:setMode("lobby")
ui:open(ui.admin.win)
ui.admin:fill({ owner = true, hit = true, list = { { id = "5", name = "sakura_dev" } }, people = { { id = "6", name = "Mio2020", show = "Mio" } } })
--@admingift
ui.admin.mode = "gift"
ui.admin:fill({ owner = true, hit = false, list = {}, gifts = { { id = "5", name = "sakura_dev" } }, people = { { id = "6", name = "Mio2020", show = "Mio" } } })
--@adminsay
ui.admin.mode = "admin"
ui:closeAll()
ui:setMode("lobby")
ui.admin:say({ n = "Parefy2", m = "今からロビーでダイヤの雨を降らせます！みんな集まれ！" })
--@rain
ui:closeAll()
ui:setMode("lobby")
do
	local RU = __req("RainUI")
	ui.rain = RU.new(ui)
	ui.rain.frame.Parent = ui.title.Parent
	local n = workspace:GetServerTimeNow()
	workspace:SetAttribute("HA_Ev_coin", n + 23)
	ctx.state.profile.Drop = { Day = math.floor((n + 32400) / 86400), coin = 120, dia = 30, hit = 0 }
	ui.rain:step()
end
--@rainnext
do
	local RU = __req("RainUI")
	workspace:SetAttribute("HA_Ev_coin", nil)
	local o = RU.now
	RU.now = function() return 1798207200 + 48 end
	ctx.state.profile.Drop = { Day = math.floor((1798207200 + 32400) / 86400), coin = 120, dia = 30, hit = 0 }
	ui.rain:step()
	RU.now = o
end
--@adminset
if ui.rain then ui.rain.frame.Visible = false end
ui:closeAll()
ui.admin.band.Visible = false
ui.adminBtn.Visible = true
ui:open(ui.setWin)
--@avatarlow
ui:closeAll()
rawset(ctx, "cam", {})
ui.avatar:open("beast")
--@tutlow
ui.avatar:close()
ui.tutWin.Visible = true
ui.tut.go(5)
--@offerhome
do
	local OC = require(game:GetService("ReplicatedStorage").Shared.Config.OfferConfig)
	OC.Id = 777
	ui:closeAll()
	ui:setMode("lobby")
	ui:setMyRoom(nil)
	local pr = ui.ctx.state.profile
	pr.Skins, pr.SkinOn, pr.Offer = {}, {}, { At = os.time() - 4000, Seen = true }
	ui.pass:refresh()
	ui.offer:refresh()
end
--@storyrock
ui:openStory()
ui:setStory({ beast = 7, plant = 7, ice = 7, volt = 7, melody = 6 }, {}, {})
ui:_showChapter("melody")
ui.storyTabList.CanvasPosition = Vector2.new(0, 560)
--@typesnew
ctx.state.profile.OwnedJobs = { beast = true, melody = true }
ui:open(ui.typeWin)
for _, c in ui.typeWin:FindFirstChildWhichIsA("ScrollingFrame", true):GetChildren() do
	if c:IsA("GuiObject") then
		c.Visible = false
		for _, t in c:GetDescendants() do if t:IsA("TextLabel") and (t.Text == "メロディ" or t.Text == "パピヨン" or t.Text == "ミラー") then c.Visible = true end end
	end
end
--@createnew
ui:open(ui.createWin)
for _, c in ui.createWin:GetDescendants() do if c:IsA("ScrollingFrame") then c.CanvasPosition = Vector2.new(520, 520) end end
--@avatarnew
ui:closeAll()
rawset(ctx, "cam", {})
ui.avatar:open("melody")
--@avatarbee
ui:closeAll()
rawset(ctx, "cam", {})
ui.avatar:open("bee")
--@avatardiva
ui:closeAll()
rawset(ctx, "cam", {})
ui.avatar:open("diva")
--@createskin
ui:closeAll()
ui:open(ui.createWin)
for _, c in ui.createWin:GetDescendants() do if c:IsA("ScrollingFrame") then c.CanvasPosition = Vector2.new(900, 900) end end
--@news
ui:open(ui.news.win)
--@offer
ui.offer:open()
--@avatarduck
ui:closeAll()
rawset(ctx, "cam", {})
ui.ctx.state.profile.Diamonds = 620
ui.avatar:open("duck")
--@avatarrice
ui:closeAll()
rawset(ctx, "cam", {})
ui.ctx.state.profile.Diamonds = 620
ui.avatar:open("onigiri")

--@pet
ui:closeAll()
ctx.state.profile.Pets = { Own = { slime = true, wolf = true }, On = "slime" }
ctx.state.coins = 5200
ctx.state.profile.Pets.Xp = { slime = 75 }
ui.pet:open()
--@pet2
ui:closeAll()
ctx.state.profile.Pets = { Own = { slime = true, wolf = true, dragon = true }, On = "dragon", Xp = { slime = 75, dragon = 550, wolf = 550 } }
ui.pet:open()
--@petride
ui:closeAll()
ui.setMenuOpen(false)
ui.setQuestOpen(false)
ui.pet:refresh()
--@petegg
ui:closeAll()
ctx.state.profile.Pets = { Own = { slime = true, wolf = true }, On = "slime" }
ctx.state.coins = 5200
ui.pet:open("fire")
--@petset
ui:closeAll()
ui:open(ui.setWin)
--@pethome
ui:closeAll()
ui.setQuestOpen(false)
--@battle
ui:closeAll()
ui.setMenuOpen(false)
ui.setQuestOpen(false)
ui.raidBadge.Visible = true
ui.battle:set(true)
--@battleopen
ui:closeAll()
ui.battle:set(false)
ui.setQuestOpen(true)
--@eggs
ui:closeAll()
ctx.state.profile.Pets = { Own = { slime = true, wolf = true, bee = true }, On = "slime", Xp = {} }
ctx.state.profile.Diamonds = 300
ctx.state.coins = 5200
ui.pet._choose = function() return false end
ui.pet:openEggs()
--@eggpick
ui:closeAll()
ctx.state.profile.Pets = { Own = { slime = true, bee = true }, On = "slime", Xp = {} }
ctx.state.profile.Diamonds = 300
ctx.state.coins = 5200
ui.pet._choose = nil
ui.pet:openEggs()
ui.pet.pick = "dragon"
ui.pet:refresh()
--@eggwarm
ui:closeAll()
ctx.state.profile.Pets = { Own = { slime = true }, On = "slime", Xp = {}, Egg = { Id = "coin", Left = 2 } }
ui.pet:openEggs()
--@eggready
ui:closeAll()
ctx.state.profile.Pets = { Own = { slime = true }, On = "slime", Xp = {}, Egg = { Id = "star", Left = 0 } }
ui.pet:openEggs()
--@farmgift
ctx.state.profile.Pets = { Own = {}, On = "", Xp = {} }
ui:openFarm()
--@petrush
ctx.state.profile.Pets = { Own = {}, On = "", Xp = {} }
ui.pet:open("slime")
--@avatarfull
ui:closeAll()
rawset(ctx, "cam", {})
ui.avatar:open("moon")
ui.avatar:_change()

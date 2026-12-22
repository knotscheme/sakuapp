--@profile
{ Coins = 1280, OwnedAuras = { none = true, toxic = true }, Aura = "toxic", Job = "beast", OwnedJobs = { beast = true, flame = true, plant = true, rock = true, magnet = true }, Story = { beast = 3 }, Medals = 40 }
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
--@raid
ui:open(ui.raidWin)
--@farm
ui:open(ui.farmWin)
--@rank
ui:open(ui.rankWin)
--@match
ui:closeAll()
ui:setMyRoom(nil)
ui:setMode("match")
ui:setFighters({ { id = 1, name = "Tester", job = "beast", pct = 48, stocks = 3, meter = 60 }, { id = 2, name = "さくら", job = "flame", pct = 112, stocks = 3, meter = 100 }, { id = 3, name = "ボルト兵", job = "volt", pct = 23, stocks = 3, meter = 10, bot = true }, { id = 4, name = "Mio", job = "slime", pct = 0, stocks = 3, meter = 0 } })
ui:setFighters({ { id = 1, name = "Tester", job = "beast", pct = 48, stocks = 3, meter = 60 }, { id = 2, name = "さくら", job = "flame", pct = 112, stocks = 1, meter = 100 }, { id = 3, name = "ボルト兵", job = "volt", pct = 23, stocks = 2, meter = 10, bot = true }, { id = 4, name = "Mio", job = "slime", pct = 0, stocks = 0, meter = 0, out = true } })
--@emote
ui:closeAll()

--!strict
-- 部屋（ルーム）管理。同一サーバー内に RoomCount 個のアリーナ。
-- 状態: Waiting → Countdown → InMatch → Results → Waiting（メンバーはそのまま＝自動で再戦）
-- 将来 MemoryStore + ReservedServer 方式に替えるときは「backend」を差し替える：
--   backend.startMatch(room) がローカルでは MatchService.start、分散版では ReserveServer+Teleport になる想定。
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
local Validate = require(Shared:WaitForChild("Validate"))

local RoomService = {}
RoomService.__index = RoomService

export type Room = {
	Id: number,
	StageIndex: number,
	StageId: string,
	State: string,
	Members: { any },
	Host: any?,
	StateEnds: number,
	MatchId: string?,
}

-- deps: { net, clock = () -> number, backend = { startMatch(room), midJoin(room, plr) -> (bool, err?), leaveMatch(room, plr) } }
function RoomService.new(deps: any)
	local self = setmetatable({}, RoomService)
	self.net = deps.net
	self.clock = deps.clock or os.clock
	self.backend = deps.backend
	self.rooms = {} :: { Room }
	self.byPlayer = {} :: { [any]: Room }
	for i = 1, GameConfig.RoomCount do
		local si = ((i - 1) % #StageConfig.List) + 1
		self.rooms[i] = {
			Id = i,
			StageIndex = si,
			StageId = StageConfig.List[si].StageId,
			State = "Waiting",
			Members = {},
			Host = nil,
			StateEnds = 0,
			MatchId = nil,
		}
	end
	self._dirty = true
	return self
end

function RoomService:roomOf(plr: any): Room?
	return self.byPlayer[plr]
end

function RoomService:get(id: number): Room?
	return self.rooms[id]
end

function RoomService:info(room: Room)
	local st = StageConfig.ById[room.StageId]
	local members = {}
	for _, m in room.Members do
		table.insert(members, { UserId = m.UserId, Name = m.DisplayName or m.Name })
	end
	return {
		Id = room.Id,
		StageId = room.StageId,
		StageName = st and st.Name or room.StageId,
		State = room.State,
		Count = #room.Members,
		Max = GameConfig.MaxPlayers,
		TimeLeft = math.max(0, math.ceil(room.StateEnds - self.clock())),
		HostUserId = room.Host and room.Host.UserId or nil,
		Members = members,
	}
end

function RoomService:list()
	local out = {}
	for _, r in self.rooms do
		table.insert(out, self:info(r))
	end
	return out
end

function RoomService:_changed(room: Room?)
	self._dirty = true
	if room and self.net then
		self.net:fireList(room.Members, "MyRoom", self:info(room))
	end
end

-- 送信（tick から呼ぶ。変更があったときだけ全員へ一覧を送る）
function RoomService:flush()
	if self._dirty and self.net then
		self._dirty = false
		self.net:fireAll("RoomsChanged", self:list())
	end
end

function RoomService:_setState(room: Room, state: string, duration: number?)
	room.State = state
	room.StateEnds = self.clock() + (duration or 0)
	self:_changed(room)
end

function RoomService:join(plr: any, roomId: any): (boolean, string?)
	if not Validate.int(roomId, 1, #self.rooms) then
		return false, "BAD_ROOM"
	end
	local room = self.rooms[roomId]
	local cur = self.byPlayer[plr]
	if cur == room then
		return false, "ALREADY_IN_ROOM"
	end
	if cur then
		if cur.State == "InMatch" then
			return false, "IN_MATCH"
		end
		self:leave(plr)
	end
	if #room.Members >= GameConfig.MaxPlayers then
		return false, "ROOM_FULL"
	end
	if room.State == "InMatch" then
		-- 途中参加は残り時間が十分あるときだけ
		local ok, err = true, nil
		if self.backend and self.backend.midJoin then
			ok, err = self.backend.midJoin(room, plr)
		end
		if not ok then
			return false, err or "MATCH_ENDING"
		end
	end
	table.insert(room.Members, plr)
	self.byPlayer[plr] = room
	if not room.Host then
		room.Host = plr
	end
	self:_changed(room)
	return true
end

function RoomService:leave(plr: any): (boolean, string?)
	local room = self.byPlayer[plr]
	if not room then
		return false, "NOT_IN_ROOM"
	end
	local i = table.find(room.Members, plr)
	if i then
		table.remove(room.Members, i)
	end
	self.byPlayer[plr] = nil
	if room.Host == plr then
		room.Host = room.Members[1]
	end
	if room.State == "InMatch" and self.backend and self.backend.leaveMatch then
		self.backend.leaveMatch(room, plr)
	end
	if room.State == "Countdown" and #room.Members < GameConfig.MinPlayers then
		self:_setState(room, "Waiting")
	end
	self:_changed(room)
	if self.net then
		self.net:fire(plr, "MyRoom", nil)
	end
	return true
end

-- ホストが「すぐはじめる」
function RoomService:startNow(plr: any): (boolean, string?)
	local room = self.byPlayer[plr]
	if not room then
		return false, "NOT_IN_ROOM"
	end
	if room.Host ~= plr then
		return false, "NOT_HOST"
	end
	if #room.Members < GameConfig.MinPlayers then
		return false, "NEED_PLAYERS"
	end
	if room.State ~= "Waiting" and room.State ~= "Countdown" then
		return false, "BAD_STATE"
	end
	local remain = room.StateEnds - self.clock()
	if room.State == "Waiting" or remain > GameConfig.HostStartCountdown then
		self:_setState(room, "Countdown", GameConfig.HostStartCountdown)
	end
	return true
end

-- MatchService から：試合終了 → 結果表示
function RoomService:matchEnded(room: Room)
	room.MatchId = nil
	-- 次のステージへ
	room.StageIndex = (room.StageIndex % #StageConfig.List) + 1
	room.StageId = StageConfig.List[room.StageIndex].StageId
	self:_setState(room, "Results", GameConfig.ResultsTime)
end

function RoomService:tick()
	local now = self.clock()
	for _, room in self.rooms do
		local n = #room.Members
		if room.State == "Waiting" then
			if n >= GameConfig.MinPlayers then
				self:_setState(room, "Countdown", GameConfig.CountdownTime)
			end
		elseif room.State == "Countdown" then
			if n < GameConfig.MinPlayers then
				self:_setState(room, "Waiting")
			elseif now >= room.StateEnds then
				room.State = "InMatch"
				room.StateEnds = now + GameConfig.MatchTime
				if self.backend and self.backend.startMatch then
					self.backend.startMatch(room)
				end
				self:_changed(room)
			end
		elseif room.State == "Results" then
			if now >= room.StateEnds then
				self:_setState(room, "Waiting")
			end
		end
	end
	self:flush()
end

return RoomService

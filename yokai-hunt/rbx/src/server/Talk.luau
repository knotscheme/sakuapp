--!strict
-- 御札と、設定の受け付け。自分で書いた言葉はここを通らず、Roblox のチャット（検閲と年齢の決まりを含む）で送られる
local Text = game:GetService("TextService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Words = require(Shared.Words)
local Save = require(script.Parent.Save)
local EVERY = 10 -- 決まった言葉を、だれにでも送れる間隔
return function(Act: RemoteEvent, Fx: RemoteEvent)
	local tries: { [Player]: { at: number, n: number } } = {}
	local last: { [Player]: number }, set: { [Player]: number } = {}, {}
	Act.OnServerEvent:Connect(function(p, name, a, b)
		local now = os.clock()
		if name == "stamp" and typeof(a) == "number" and Words.ja[a] then
			if now - (last[p] or -99) < EVERY then return end
			last[p] = now
			local ok, s = pcall(function() return Text:FilterStringAsync(Words.ja[a], p.UserId):GetNonChatStringForBroadcastAsync() end)
			if ok and s == Words.ja[a] and p.Parent then Fx:FireAllClients("stamp", p.UserId, a) end
		elseif name == "read" and typeof(a) == "string" and #a < 16 then Save.read(p, a)
		elseif name == "option" and typeof(a) == "string" and typeof(b) == "string" and #b <= 80 then
			if now - (set[p] or -99) < 0.08 then return end
			set[p] = now
			Save.option(p, a, b)
		elseif name == "code" and typeof(a) == "string" and #a <= 40 then
			local t = tries[p] or { at = -99, n = 0 }
			tries[p] = t
			if now - t.at < (t.n >= 5 and 30 or 1) then Fx:FireClient(p, "code", t.n >= 5 and "続けて間違えたので、少し待ってから" or "少し待ってから、もう一度") return end
			local s, good = Save.code(p, a)
			t.at, t.n = now, good and 0 or t.n + 1
			Fx:FireClient(p, "code", s, good)
		end
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(p) last[p], set[p], tries[p] = nil, nil, nil end)
end

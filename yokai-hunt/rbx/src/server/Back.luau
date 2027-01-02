--!strict
-- 落ちた人が、同じ狩りへ戻るための控え。
-- 人ごとに「どの専用サーバーにいたか」、専用サーバーごとに「道をどこまで進んだか」を、しばらくの間だけ残す
local Http = game:GetService("HttpService")
local Back = { code = nil :: string?, ch = nil :: string?, lv = 1 }
local LONG, SHORT = 14400, 1800 -- 出発した時は四時間、落ちてからは三十分
local map: any = nil
pcall(function() map = game:GetService("MemoryStoreService"):GetHashMap("Hunt1") end)
local busy = 0
local function run(f: () -> ()): boolean
	busy += 1
	local ok, e = false, nil
	for i = 1, 3 do
		ok, e = pcall(f)
		if ok then break end
		task.wait(0.6 * i)
	end
	busy -= 1
	if not ok then warn("控えを扱えない", e) end
	return ok
end
local function put(k: string, v: any, sec: number) run(function() map:SetAsync(k, v, sec) end) end
local function get(k: string): any
	local v: any = nil
	run(function() v = map:GetAsync(k) end)
	return typeof(v) == "table" and v or nil
end
local function room(): string return "s" .. game.PrivateServerId end

---------------------------------------------------------------- 里の側
function Back.set(ids: { number }, sid: string, code: string, ch: string, lv: number)
	put("s" .. sid, { code = code, ch = ch, lv = lv }, LONG)
	for _, id in ids do put("u" .. id, { code = code, ch = ch, lv = lv }, LONG) end
end
function Back.of(id: number): any
	local v = get("u" .. id)
	return v and typeof(v.code) == "string" and typeof(v.ch) == "string" and v or nil
end
function Back.clear(ids: { number }) for _, id in ids do task.spawn(run, function() map:RemoveAsync("u" .. id) end) end end

---------------------------------------------------------------- 狩り場の側
-- 自分の控えを読む。前に閉じた狩りの続きなら、進み具合が入っている
function Back.load(): any
	for i = 1, 4 do -- 里が書き終える前に、こちらが先に開くことがある
		local v = get(room())
		if v and typeof(v.code) == "string" then
			Back.code, Back.ch, Back.lv = v.code, v.ch, v.lv or 1
			local ok, s = pcall(function() return v.snap and Http:JSONDecode(v.snap) end)
			return ok and s or nil
		end
		task.wait(i)
	end
	return nil
end
local last, at = "", -1e9
function Back.keep(snap: any, now: boolean?)
	if not Back.code then return end
	local s = snap and Http:JSONEncode(snap) or ""
	if s == last or not now and os.clock() - at < 5 then return end
	last, at = s, os.clock()
	task.spawn(put, room(), { code = Back.code, ch = Back.ch, lv = Back.lv, snap = s ~= "" and s or nil }, LONG)
end
function Back.hold(id: number, short: boolean) -- 落ちた人・もう一度挑む人の控えを、書き直す
	if Back.code then task.spawn(put, "u" .. id, { code = Back.code, ch = Back.ch, lv = Back.lv }, short and SHORT or LONG) end
end
function Back.start()
	game:BindToClose(function() local t = 0; while busy > 0 and t < 15 do t += task.wait(0.1) end end)
end
return Back

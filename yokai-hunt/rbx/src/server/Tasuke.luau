--!strict
-- 助け舟の時計。同じ所で止まっている秒を数え、State の Tasuke（0〜3。4 は綴が進めている間）で画面へ知らせる
-- 3 になると「綴に頼む」が出る。頼まれたら、その謎が解けるまで、正しい手順を一つずつ代わりに進める
local T = require(game:GetService("ReplicatedStorage").Shared.Tasuke) :: any
local Stage = require(game:GetService("ReplicatedStorage").Shared.Stage) :: any
local S = {}
local acc, auto, nextAt, step, run = 0, false, 0, "", -1
local seen: { [string]: boolean } = {}
function S.call(State: Instance) if State:GetAttribute("Tasuke") == 3 then auto, nextAt = true, 0 end end
function S.tick(Chapter: any, State: Instance, cast: (string, ...any) -> (), busy: boolean, l: { { number } }, now: number, dt: number)
	local function put(v: number) if State:GetAttribute("Tasuke") ~= v then State:SetAttribute("Tasuke", v) end end
	if Chapter.step ~= step or Chapter.run ~= run then step, run, acc, auto, seen = Chapter.step, Chapter.run, 0, false, {} end
	local far = -1e9
	for _, q in l do far = math.max(far, q[2]) end
	local get = function(k: string): any return State:GetAttribute(k) end
	local q = not busy and (get("Wave") or 0) == 0 and T.next(step, get, far) or nil
	if not q then put(0) return end
	local sig = q.what .. "|" .. tostring(get("Fork")) .. tostring(get("Kai")) .. tostring(get("Room"))
	if not seen[sig] then seen[sig] = true; acc = 0 end -- 一つ進んだ。間違えて前の所へ戻った時は、数え直さない
	acc += dt
	if Stage.jo and Stage.n == Stage.jo and acc >= T.AT[3] then auto = true end -- 序章：まだ綴に会っていないので、頼まなくても進める
	if not auto then put(acc >= T.AT[3] and 3 or acc >= T.AT[2] and 2 or acc >= T.AT[1] and 1 or 0) return end
	put(4)
	if now < nextAt then return end
	nextAt = now + 1.7
	if q.what == "@aruku" then Chapter.tick({ { q.x, q.y } }, now) -- 正しい出口を、通った事にする
	elseif q.what == "@koeru" then cast("warp", q.x, q.y + 2.6, "tasuke")
	else Chapter.look(q.what, q.x, q.y) end
end
return S

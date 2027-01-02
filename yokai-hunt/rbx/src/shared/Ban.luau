--!strict
-- 番付：①主を一人で祓う速さ（章ごと・難しさごと）②祓った数。上から五十人
local Stage = require(script.Parent:WaitForChild("Stage")) :: any
local B = { top = 50, wait = 60, title = 10, keep = 7 } -- title: 何位までに称号が付くか　keep: 何日で消えるか（番付を見直すと、また付く）
-- 番付の名：「t_章_難しさ」か「kills」か「dan」（今月の段位）。知らない名は nil
function B.read(id: any): (string?, number?, number?)
	if id == "kills" or id == "dan" or id == "tou" and (require(script.Parent.Config) :: any).tou then return id end
	if typeof(id) ~= "string" then return nil end
	local n, lv = string.match(id, "^t_(%d+)_(%d)$")
	local a, b = tonumber(n), tonumber(lv)
	if a and b and Stage.boss[a] and Stage.name[a] and b >= 1 and b <= 3 then return "t", a, b end
	return nil
end
function B.id(n: number, lv: number): string return "t_" .. n .. "_" .. lv end
-- 百分の一秒 → 「一分なら 1分02秒34」
function B.time(v: number): string
	local s = v // 100
	return (s >= 60 and s // 60 .. "分" or "") .. string.format(s >= 60 and "%02d秒%02d" or "%d秒%02d", s % 60, v % 100)
end
-- 称号：控えた字「日:位:番付の名」→ 名札に出す言葉。古い物・おかしな物は ""
function B.word(s: any, today: number, yokai: any): string
	local d, r, id = string.match(tostring(s or ""), "^(%d+):(%d+):([%w_]+)$")
	local k, n, lv = B.read(id)
	local day, rank = tonumber(d), tonumber(r)
	if not k or not day or not rank or rank < 1 or rank > B.title or today - day >= B.keep or day > today then return "" end
	return (k == "kills" and "祓った数" or k == "dan" and "手合わせ" or k == "tou" and "百灯の塔" or yokai[Stage.boss[n]].name .. "祓い" .. ({ "", "・鬼", "・地獄" })[lv]) .. "　" .. ({ "一", "二", "三", "四", "五", "六", "七", "八", "九", "十" })[rank] .. "位"
end
return B

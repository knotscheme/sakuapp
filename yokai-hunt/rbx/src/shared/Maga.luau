--!strict
-- 勾玉（画面の字は「まが玉」）。めったに手に入らず、集めると課金の装い一着と替えられる。人に渡せない。ロバックスでは売らない。強さには関わらない
-- 持っている数 ＝ 章を終えた分（won から数える。二重に付かず、前に終えた人にも付く）＋ mat.maga（依頼と主の分。使うと減るので、負にもなる）
local C, Stage, Outfit = require(script.Parent.Config) :: any, require(script.Parent.Stage) :: any, require(script.Parent.Outfit) :: any
local M = {}
M.on = C.maga == true
M.cost = 150
M.step = { 2, 3, 5 } -- その章を、並・鬼・地獄で初めて終えた時
M.irai = 1 -- 依頼を三つとも納めた日
M.rare = 0.05 -- 地獄の主が落とす見込み
M.last = 8 -- 数える章
function M.earned(won: { [string]: boolean }): number
	local n = 0
	for i = 1, M.last do
		local id = Stage.ids[i]
		if id then for lv, v in M.step do if won[lv == 1 and id or id .. "_" .. lv] then n += v end end end
	end
	return n
end
function M.have(d: any): number return M.earned(d.won) + (d.mat.maga or 0) end
function M.can(id: string): boolean local o = Outfit.of[id]; return M.on and o ~= nil and o.pass > 0 and not o.dev end -- 替えられるのは、課金の装いだけ
return M

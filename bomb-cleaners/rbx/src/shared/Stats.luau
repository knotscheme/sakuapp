--!strict
-- キャラの強さ（Lv で伸びる）。サーバーとクライアントで同じ計算をする
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS:WaitForChild("Config"))
local R, PR = Config.Rule, Config.Progress

local M = {}

local function ch(ci: number): any
	return Config.Characters[ci] or Config.Characters[1]
end

function M.tier(lv: number): number
	local t = 1
	for i, at in PR.TIER_AT do
		if lv >= at then
			t = i
		end
	end
	return t
end

function M.maxHp(lv: number): number
	return R.HP + (M.tier(lv) - 1) * PR.HP_PER_TIER
end

function M.speed(ci: number, lv: number): number
	local c = ch(ci)
	return (c.speed or 1) + (c.growSpeed or 0) * (lv - 1)
end

function M.blast(ci: number, lv: number): number
	local c = ch(ci)
	return (c.blast or 0) + (if c.blastAt and lv >= c.blastAt then 1 else 0)
end

function M.fuse(ci: number, lv: number): number
	local c = ch(ci)
	return (c.fuse or R.FUSE) + (c.growFuse or 0) * (lv - 1)
end

function M.itemRate(ci: number, lv: number): number
	local c = ch(ci)
	return (c.itemRate or 1) + (c.growItem or 0) * (lv - 1)
end

-- 画面に出す一言（今の Lv の持ち味）
function M.traitText(ci: number, lv: number): string
	local c = ch(ci)
	if c.id == "minato" then
		return string.format("移動 ×%.2f", M.speed(ci, lv))
	elseif c.id == "chloe" then
		return string.format("爆風 +%d", M.blast(ci, lv))
	elseif c.id == "rin" then
		return string.format("導火線 %.2f秒", M.fuse(ci, lv))
	elseif c.id == "sanen" then
		return string.format("移動 ×%.2f　導火線 %.2f秒", M.speed(ci, lv), M.fuse(ci, lv))
	elseif c.id == "surao" then
		return string.format("爆風 +%d　導火線 %.2f秒", M.blast(ci, lv), M.fuse(ci, lv))
	elseif c.id == "hanachan" then
		return string.format("移動 ×%.2f　アイテム ×%.2f", M.speed(ci, lv), M.itemRate(ci, lv))
	end
	return string.format("アイテム ×%.2f", M.itemRate(ci, lv))
end

function M.charIndex(id: string): number?
	for i, c in Config.Characters do
		if c.id == id then
			return i
		end
	end
	return nil
end

return M

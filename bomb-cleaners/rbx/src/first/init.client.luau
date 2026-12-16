-- スタート時のロード画面（ロブロックスの読み込み画面のかわり）
-- ストーリーの現場へ移ってきたときは、ストーリーの絵を出す
local RF = game:GetService("ReplicatedFirst")
local Players = game:GetService("Players")
local TPS = game:GetService("TeleportService")

local LoadUI = require(script:WaitForChild("LoadUI"))

RF:RemoveDefaultLoadingScreen()

local me = Players.LocalPlayer
local pgui = me:WaitForChild("PlayerGui")

local kind = "start"
local ok, td = pcall(function()
	return TPS:GetLocalPlayerTeleportData()
end)
if ok and type(td) == "table" and td.mode == "story" then
	kind = "story"
end

local g = LoadUI.make(kind)
g.Parent = pgui
local t0 = os.clock()

if not game:IsLoaded() then
	game.Loaded:Wait()
end
-- 画面の準備ができるまで（クライアントが BC_Ready を立てる）。最大25秒
while not me:GetAttribute("BC_Ready") and os.clock() - t0 < 25 do
	task.wait(0.1)
end
-- 一瞬で消えないように、最低1.5秒は見せる
local left = 1.5 - (os.clock() - t0)
if left > 0 then
	task.wait(left)
end
LoadUI.fadeOut(g, 0.6)

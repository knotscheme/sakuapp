-- スタート時のロード画面（ロブロックスの読み込み画面のかわり）
-- ストーリーの現場へ移ってきたときは、ストーリーの絵を出す
local RF = game:GetService("ReplicatedFirst")
local Players = game:GetService("Players")
local TPS = game:GetService("TeleportService")

local LoadUI = require(script:WaitForChild("LoadUI"))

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
-- 自分のロード画面を出してから、ロブロックスの読み込み画面を消す（間に空が見えないように）
RF:RemoveDefaultLoadingScreen()
local t0 = os.clock()

if not game:IsLoaded() then
	game.Loaded:Wait()
end
-- 絵と音を先に読み込む（読み込み中の数を表示）。最大40秒
local CP = game:GetService("ContentProvider")
local RS = game:GetService("ReplicatedStorage")
local list = {}
pcall(function()
	local shared = RS:WaitForChild("Shared", 10)
	local spr = require(shared:WaitForChild("Sprites")) :: any
	for _, id in spr.IMG do
		table.insert(list, id)
	end
	local snd = require(shared:WaitForChild("Sounds")) :: any
	for _, id in snd do
		table.insert(list, id)
	end
end)
local loadL = g:FindFirstChild("Load", true) :: TextLabel?
local done, total = 0, #list
local finished = false
task.spawn(function()
	pcall(function()
		CP:PreloadAsync(list, function()
			done += 1
		end)
	end)
	finished = true
end)
local t1 = os.clock()
while not finished and os.clock() - t1 < 40 do
	if loadL and total > 0 then
		loadL:SetAttribute("Pct", math.floor(done / total * 100))
	end
	task.wait(0.1)
end
-- 画面の準備ができるまで（クライアントが BC_Ready を立てる）。最大15秒
while not me:GetAttribute("BC_Ready") and os.clock() - t1 < 15 do
	task.wait(0.1)
end
-- 一瞬で消えないように、最低2.5秒は見せる
local left = 2.5 - (os.clock() - t0)
if left > 0 then
	task.wait(left)
end
LoadUI.fadeOut(g, 0.6)

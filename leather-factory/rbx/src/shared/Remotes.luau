-- 通信の 口を まとめて 作る（サーバーが 作り、画面は 待つ）
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = {
	"Shoot", -- 画面 → サーバー：ふわふわ銃を 撃った（ねらった 位置）
	"Req", -- 画面 → サーバー：ボタンの 操作（{t=...}）
	"Msg", -- サーバー → 画面：状態や 演出（{t=...}）
}

local M = {}
local folder
if RunService:IsServer() then
	folder = RS:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = RS
	end
	for _, n in NAMES do
		if not folder:FindFirstChild(n) then
			local e = Instance.new("RemoteEvent")
			e.Name = n
			e.Parent = folder
		end
	end
else
	folder = RS:WaitForChild("Remotes")
end
for _, n in NAMES do
	M[n] = folder:WaitForChild(n)
end
return M

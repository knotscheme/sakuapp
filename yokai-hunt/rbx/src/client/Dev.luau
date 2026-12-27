--!strict
-- 里の西の奥、開発者の家。本人と、刀掛けの「結灯」、コミュニティに入った人への贈り物
local RS, Players = game:GetService("ReplicatedStorage"), game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local C, Swords = require(Shared.Config), require(Shared.Swords) :: any
local M = C.M
local me = Players.LocalPlayer
local RACK = { -16.3, -13.4, 128 } -- tools/village_dev.py の刀掛け
local LINES = {
	{ "開発者「この里の灯りは、一つずつ、手で点けました」", "開発者「だから、消えると、すぐに分かるんです」" },
	{ "開発者「鬼は、はじめ、もっと小さかったんですよ」", "開発者「見上げるくらいが、いちばん怖い。……そうでしょう」" },
	{ "開発者「おかしな所を見つけたら、教えてください」", "開発者「直すのが、わたしの仕事です。昼でも、夜でも」" },
	{ "開発者「霧の先に、まだ、書いていない道があります」", "開発者「……書き終えるまで、待っていてください」" },
}
return function(X: any): any
	local at, Hud, Fx, Puppet, Act = X.at, X.Hud, X.Fx, X.Puppet, X.Act
	local Q: any = { n = 0 }
	-- 模型がまだ届いていない時は、出さない
	function Q.make(): any
		local p = Puppet.new("hero", nil, "kaihatsu")
		p:wield("pc")
		local play = p.play
		p.play = function(self: any, n: string, o: any?) play(self, n == "talk" and "idle" or n, o) end -- 話す時は、パソコンを閉じて抱える
		return p
	end
	-- 刀掛けの結灯。鞘に納めて掛けておく。もう持っている人には、空の刀掛け
	local laid: { any } = {}
	local function lay()
		local rack = RS:WaitForChild("Models"):FindFirstChild("Swords")
		local has = me:GetAttribute("Gift") == true
		for _, o in laid do o:Destroy() end
		laid = {}
		if has or not rack then return end
		local e, u = Vector3.new(-1, 0, 0), Vector3.yAxis
		local c = CFrame.new(at(RACK[1], RACK[2], 0)) * CFrame.Angles(0, math.rad(RACK[3]), 0) * CFrame.fromMatrix(Vector3.new(0, 1.045 * M, 0), -u, e, -Vector3.zAxis) * CFrame.new(Vector3.new(-0.02, -0.20, 0) * M)
		for _, n in { "Blade", "Hilt", "Sheath" } do
			local s, b = rack:FindFirstChild("yuibi_" .. n), Swords.yuibi and Swords.yuibi[n]
			if not s or not b then continue end
			local o = s:Clone() :: any
			o.CFrame = c * CFrame.new(Vector3.new(-b[1], b[3], b[2]) * M)
			o.Parent = workspace
			table.insert(laid, o)
		end
	end
	lay()
	me:GetAttributeChangedSignal("Gift"):Connect(lay)
	local function ask() Act:FireServer("gift") end
	-- サーバーの返事。need: まだ入っていない → その場で参加の窓を出し、入ったら続けて受け取る
	function Q.reply(k: string)
		if k == "fail" then Hud.tip("いまは確かめられない。少し待ってから、もう一度"); task.delay(5, function() Hud.tip("") end) return end
		Hud.say({ "開発者「この刀は、仲間になってくれた人に、渡しています」", "開発者「コミュニティに入ったら、もう一度、声を掛けてください」" }, function()
			local ok, r = pcall(function() return (game:GetService("GroupService") :: any):PromptJoinAsync(C.group) end)
			if ok and (r == (Enum :: any).GroupMembershipStatus.Joined or r == (Enum :: any).GroupMembershipStatus.AlreadyMember) then task.wait(0.5); ask() end
		end)
	end
	function Q.talk(f: any, over: () -> ())
		local menu: { any } = { { "話をする", function()
			Q.n = Q.n % #LINES + 1
			Hud.say(LINES[Q.n], over)
		end }, { "やめる", over } }
		if me:GetAttribute("Gift") ~= true then table.insert(menu, 1, { "結灯を受け取る", function() over(); ask() end }) end
		Fx.sound("rustle", nil, 0.4)
		Hud.menu("開発者", me:GetAttribute("Gift") and "開発者「その刀、似合っていますよ」" or "コミュニティに入った人へ、刀を一本", menu)
	end
	Q.look = { RACK[1], RACK[2], "刀掛けを見る", function()
		Hud.say(me:GetAttribute("Gift") and { "空の刀掛けだ。", "灯りの跡だけが、うっすらと残っている。" } or { "「結灯」。鍔の格子の奥で、小さな灯りが揺れている。", "開発者に声を掛ければ、もらえるらしい。" })
	end, 1.7, nil, "見る" }
	return Q
end

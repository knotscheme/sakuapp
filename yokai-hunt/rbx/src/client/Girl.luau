--!strict
-- 里を歩く、花の着物の女の子。話しかけると、十五分に一度、拾った物をくれる
local RS = game:GetService("ReplicatedStorage")
local Forge = require(RS:WaitForChild("Shared").Forge)
local GIVE = { "女の子「はい、これ！　さっき、ひろったの」", "女の子「あのね、いいもの、みつけたよ」", "女の子「お面のひと、手、だして？」", "女の子「これ、きれいでしょ。あげる！」" }
local LATER = { "女の子「まだ、みつからないの。またあとでね」", "女の子「いま、さがしてるとこ！」", "女の子「見て見て、この帯、ちょうちょみたいでしょ」", "女の子「えへへ。こんにちは！」" }
return function(X: any): any
	local Hud, Fx, Act = X.Hud, X.Fx, X.Act
	local Q: any = { n = 0 }
	local f: any, over: any = nil, nil
	function Q.talk(who: any, done: () -> ())
		f, over = who, done
		Fx.sound("suzu", who.pos, 0.25, 1.5)
		Act:FireServer("girl")
		local mine = over
		task.delay(4, function() if over == mine then over = nil; done() end end) -- 返事が来ない時
	end
	-- サーバーの返事。k: 品 or "wait"、n: 数 or 残りの秒
	function Q.reply(k: string, n: number)
		local done = over
		if not done or not f then return end
		over = nil
		Q.n += 1
		if k == "wait" then
			local m = math.max(1, math.ceil(n / 60))
			Hud.say({ LATER[(Q.n - 1) % #LATER + 1] }, done)
			Hud.tip(`あと {m} 分ほどで、また何かくれる`)
			task.delay(4, function() Hud.tip("") end)
			return
		end
		local it = Forge.items[k]
		if not it then done() return end
		f.p:play("give", { fade = 0.3, restart = true })
		task.delay(0.8, function() Fx.sound("kin", nil, 0.45); Hud.got({ [k] = n }) end)
		Hud.say({ GIVE[(Q.n - 1) % #GIVE + 1], `「{it.name}」を {n} つ、もらった。` }, done)
	end
	return Q
end

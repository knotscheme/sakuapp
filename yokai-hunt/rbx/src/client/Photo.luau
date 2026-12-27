--!strict
-- 自動撮影：遊んでいる間の見せ場を、ゲーム自身が撮る（管理者だけ。設定の「視点と音」で入れる）
-- 文字のある絵と、無い絵を交互に撮る。写真は端末のアルバムへ。保存の窓は、必ず遊ぶ人が決める
local RS, Players, Cap = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("CaptureService") :: any
local me, State = Players.LocalPlayer, RS:WaitForChild("State")
local Photo = { on = false, list = {} :: { any }, told = "", max = 24, gap = 5, changed = nil :: (() -> ())? }
local last, n, old, asking = -99, 0, false, false
local function tell(s: string) Photo.told = s; if Photo.changed then Photo.changed() end end
local function keep(c: any)
	if c == nil or #Photo.list >= Photo.max then return end
	table.insert(Photo.list, c)
	tell("撮った数　" .. #Photo.list .. " / " .. Photo.max)
end
local function shoot()
	n += 1
	local bare = n % 2 == 0
	if not old then
		local ok = pcall(function()
			Cap:TakeScreenshotCaptureAsync(function(result: any, c: any) if result == Enum.ScreenshotCaptureResult.Success then keep(c) else tell("撮れなかった") end end, { UICaptureMode = bare and Enum.UICaptureMode.None or Enum.UICaptureMode.All })
		end)
		if ok then return end
		if #Photo.list == 0 then old = true end -- 新しい撮り方が無い時は、前からある撮り方で（文字は入る）。二つを混ぜない
	end
	if old and not pcall(function() Cap:CaptureScreenshot(keep) end) then tell("この端末では、撮れない") end
end
-- 見せ場。wait: いちばん良い所までの秒数
function Photo.mark(wait: number)
	if not Photo.on or asking or #Photo.list >= Photo.max or os.clock() - last < Photo.gap then return end
	last = os.clock() + wait
	task.delay(wait, function() if Photo.on then shoot() end end)
end
function Photo.turn(v: boolean) Photo.on = v and me:GetAttribute("Admin") == true; last = -99; tell(Photo.on and "見せ場で、ひとりでに撮る" or "") end
-- 端末のアルバムへ。場所を移ると撮った物は消えるので、狩りの終わりにも尋ねる
function Photo.save()
	if asking or #Photo.list == 0 then return end
	asking = true
	local ok = pcall(function()
		Cap:PromptSaveCapturesToGallery(Photo.list, function(got: any)
			asking = false
			local any_ = false
			if type(got) == "table" then for _, v in got do any_ = any_ or v == true end end
			if any_ then table.clear(Photo.list); tell("アルバムに保存した") else tell("まだ、保存していない") end
		end)
	end)
	if not ok then asking = false; tell("アルバムに保存できなかった") else task.delay(60, function() asking = false end) end
end
for _, k in { "Shot", "Admin" } do me:GetAttributeChangedSignal(k):Connect(function() Photo.turn(me:GetAttribute("Shot") == true) end) end
Photo.turn(me:GetAttribute("Shot") == true) -- 狩りへ移っても、入れたまま
local FxR = RS:WaitForChild("Net"):WaitForChild("Fx") :: RemoteEvent
FxR.OnClientEvent:Connect(function(k: string)
	if k == "kneel" or k == "break" then Photo.mark(0.7) elseif k == "parry" then Photo.mark(0.05) elseif k == "bangi" then Photo.mark(1.4) end
end)
me:GetAttributeChangedSignal("Musou"):Connect(function() if (me:GetAttribute("Musou") or 0) ~= 0 then Photo.mark(1.2) end end)
State:GetAttributeChangedSignal("Phase"):Connect(function()
	local p = State:GetAttribute("Phase")
	if p == "fight" then Photo.mark(2.4) elseif p == "win" then task.delay(9, function() if Photo.on and State:GetAttribute("Phase") == "win" then Photo.save() end end) end
end)
task.spawn(function() while true do task.wait(3); if Photo.on and os.clock() - last > 20 then Photo.mark(0) end end end) -- 見せ場が無くても、二十秒に一枚
return Photo

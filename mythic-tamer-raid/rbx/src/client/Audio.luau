-- 音を鳴らす（BGM の切りかえ・効果音）。表は Shared/Config/Audio
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Cfg = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Audio)

local Audio = {}
Audio.muted = false

local folder = Instance.new("Folder")
folder.Name = "MTR_Audio"
folder.Parent = SoundService

-- 効果音：名前ごとに Sound を1つ作っておき、鳴らすたびに PlayOnRemove で複製を鳴らす
local sfx = {}
local last = {}
for name, v in Cfg.sfx do
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = v[1]
	s.Volume = (v[2] or 0.5) * Cfg.sfxVolume
	s.PlaybackSpeed = v[3] or 1
	s.Parent = folder
	sfx[name] = s
end

-- 合成した効果音（ガチャ・孵化）：1本のオーディオの中の区間（PlaybackRegion）を鳴らす。表は Shared/Config/SfxSprite
local Sprite = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.SfxSprite)
local spriteBase = Instance.new("Sound")
spriteBase.Name = "SfxSprite"
spriteBase.SoundId = "rbxassetid://" .. tostring(Sprite.id)
spriteBase.Volume = 1.3 * Cfg.sfxVolume
spriteBase.PlaybackRegionsEnabled = true
spriteBase.Parent = folder
task.spawn(function()
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync({ spriteBase })
	end)
end)
local function playSprite(name: string, vol: number?)
	local r = Sprite.at[name]
	local c = spriteBase:Clone()
	c.PlaybackRegion = NumberRange.new(r[1], r[1] + r[2])
	c.Volume = spriteBase.Volume * (vol or 1)
	c.Parent = folder
	c:Play()
	task.delay(r[2] + 0.3, function()
		c:Destroy()
	end)
end

function Audio.sfx(name: string, gap: number?, vol: number?)
	if Audio.muted then
		return
	end
	if Sprite.at[name] then
		playSprite(name, vol)
		return
	end
	local s = sfx[name]
	if not s then
		return
	end
	-- 同じ音が重なりすぎないように間をあける
	local t = os.clock()
	if last[name] and t - last[name] < (gap or 0.06) then
		return
	end
	last[name] = t
	local c = s:Clone()
	c.PlaybackSpeed = s.PlaybackSpeed * (0.94 + math.random() * 0.12)
	c.Parent = folder
	c.PlayOnRemove = true
	c:Destroy()
end

-- BGM：候補を順に読み、読めたものを使う（結果は覚えておく）
local tracks = {} -- 場面 → Sound（読めなかったら false）
local cur: Sound? = nil
local want = ""

local function load(scene: string): Sound?
	if tracks[scene] ~= nil then
		return tracks[scene] or nil
	end
	tracks[scene] = false
	-- 「id:123」＝管理者が入れた曲の ID をそのまま使う
	local direct = tonumber(string.match(scene, "^id:(%d+)$"))
	for _, id in (if direct then { direct } else Cfg.bgm[scene]) or {} do
		local s = Instance.new("Sound")
		s.Name = "BGM_" .. scene
		s.SoundId = "rbxassetid://" .. tostring(id)
		s.Looped = true
		s.Volume = 0
		s.Parent = folder
		pcall(function()
			ContentProvider:PreloadAsync({ s })
		end)
		local t0 = os.clock()
		while not s.IsLoaded and os.clock() - t0 < 4 do
			task.wait(0.1)
		end
		if s.IsLoaded and s.TimeLength > 0 then
			-- 曲の終わりで止まったら、すぐ最初から（くり返し）
			s.Ended:Connect(function()
				if cur == s then
					s.TimePosition = 0
					s:Play()
				end
			end)
			tracks[scene] = s
			return s
		end
		s:Destroy()
	end
	warn("[MTR] BGM「" .. scene .. "」の音が読めませんでした（Config/Audio の ID を公開オーディオに差しかえてください）")
	return nil
end

local function fade(s: Sound, vol: number, t: number)
	TweenService:Create(s, TweenInfo.new(t), { Volume = vol }):Play()
end

function Audio.bgm(scene: string)
	if want == scene then
		return
	end
	want = scene
	task.spawn(function()
		local s = load(scene)
		if want ~= scene then
			return
		end
		if cur and cur ~= s then
			local old = cur
			fade(old, 0, 0.8)
			task.delay(0.85, function()
				if old ~= cur then
					old:Stop()
				end
			end)
		end
		cur = s
		if s then
			if not s.IsPlaying then
				s.TimePosition = 0
				s:Play()
			end
			fade(s, if Audio.muted then 0 else Cfg.bgmVolume, 1)
		end
	end)
end

-- 見張り：BGM が止まっていたら最初からかけ直す（Looped でも曲の終わりで止まることがあるため）
task.spawn(function()
	while true do
		task.wait(1)
		local s = cur
		if s and s.Parent and not s.IsPlaying and s.IsLoaded then
			s.TimePosition = 0
			s:Play()
		end
	end
end)

-- いま流している（流そうとしている）BGM の場面名（管理者の試聴のあと、もとの曲にもどすため）
function Audio.current(): string
	return want
end

-- ガチャの演出中は BGM を小さくして効果音を目立たせる
Audio.ducked = false
function Audio.duck(on: boolean)
	Audio.ducked = on
	if cur and not Audio.muted then
		fade(cur, if on then Cfg.bgmVolume * 0.2 else Cfg.bgmVolume, 0.5)
	end
end

function Audio.setMuted(m: boolean)
	Audio.muted = m
	if cur then
		fade(cur, if m then 0 else Cfg.bgmVolume, 0.3)
	end
end

return Audio

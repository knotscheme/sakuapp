--!strict
-- ことば（多言語）：LocalizationService の 翻訳表で、プレイヤーの 言語に 切りかえる
-- 画面の 決まった文字は Roblox の AutoLocalize が 自動で 訳す。
-- 数字や 名前が 入る文は ここの Lang.f を 使う（Lang.f("ROOM %d を作る", id)）。
-- サーバーでは 何も 訳さない（そのまま 返す）。
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Lang = {}

local tr: Translator? = nil
local tried = false

-- 名前の かたち（「ビースト兵」→「%s兵」の 文で 訳す）
local PATTERNS = {
	{ "^(.-)兵$", "%s兵" },
	{ "^練習人形(%d+)$", "練習人形%s" },
	{ "^レイド：(.+)$", "レイド：%s" },
}

function Lang.init(player: Player?)
	if tried then
		return
	end
	tried = true
	local p = player or Players.LocalPlayer
	if not p then
		return
	end
	local ok, r = pcall(function()
		return LocalizationService:GetTranslatorForPlayerAsync(p)
	end)
	if ok and r then
		tr = r
		return
	end
	ok, r = pcall(function()
		return LocalizationService:GetTranslatorForLocaleAsync(LocalizationService.RobloxLocaleId)
	end)
	if ok and r then
		tr = r
	end
end

-- テスト用：言語を 決めて 切りかえる（nil で もとに もどす）
function Lang.setTranslator(t: Translator?)
	tr = t
	tried = true
end

function Lang.locale(): string
	return tr and tr.LocaleId or "ja-jp"
end

function Lang.isJa(): boolean
	return string.sub(Lang.locale(), 1, 2) == "ja"
end

function Lang.t(s: string): string
	if not tr or type(s) ~= "string" or s == "" then
		return s
	end
	local ok, r = pcall(function()
		return (tr :: Translator):Translate(game, s)
	end)
	if ok and type(r) == "string" and r ~= "" then
		return r
	end
	return s
end

-- 人や キャラの 名前（「ビースト兵」「練習人形3」も 訳す）
function Lang.name(s: string): string
	if not tr or type(s) ~= "string" or s == "" then
		return s
	end
	local r = Lang.t(s)
	if r ~= s then
		return r
	end
	for _, p in PATTERNS do
		local a = string.match(s, p[1])
		if a and a ~= "" then
			local base = Lang.name(a)
			local fmt = Lang.t(p[2])
			local ok, out = pcall(string.format, fmt, base)
			if ok then
				return out
			end
		end
	end
	return s
end

-- 数字や 名前が 入る 文：文と 文字の 引数を 訳してから 入れる
function Lang.f(fmt: string, ...: any): string
	local args = table.pack(...)
	if not tr then
		return string.format(fmt, ...)
	end
	for i = 1, args.n do
		if type(args[i]) == "string" then
			args[i] = Lang.name(args[i])
		end
	end
	local ok, out = pcall(string.format, Lang.t(fmt), table.unpack(args, 1, args.n))
	if ok then
		return out
	end
	return string.format(fmt, table.unpack(args, 1, args.n))
end

if RunService:IsServer() then
	tried = true
end

return Lang

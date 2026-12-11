-- 絵を出す：アップロードしたアトラス画像（Sprites/Atlas）から切り出して EditableImage にする
-- アトラスがまだないグループは、コードに埋め込んだ「パレット＋ランレングス」の絵を使う
-- 名前は "Mon/slime_Grass" "Town/town_0_0" "Misc/avatar" のように書く
-- EditableImage が使えないときは色の四角で代わりに出す
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sprites = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sprites")
local SKINS = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Game")).SKINS

local Sprite = {}
local TOUCH = game:GetService("UserInputService").TouchEnabled and not game:GetService("UserInputService").KeyboardEnabled
Sprite.ok = true -- EditableImage が使えるか
Sprite.err = nil :: string?

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local DEC = {}
for i = 1, 64 do
	DEC[string.byte(B64, i)] = i - 1
end

local function b64decode(s: string): buffer
	local n = #s
	local pad = 0
	if string.sub(s, -2) == "==" then
		pad = 2
	elseif string.sub(s, -1) == "=" then
		pad = 1
	end
	local outLen = (n // 4) * 3 - pad
	local out = buffer.create(math.max(outLen, 0))
	local o = 0
	for i = 1, n, 4 do
		local a, b, c, d = string.byte(s, i, i + 3)
		local v = bit32.lshift(DEC[a] or 0, 18) + bit32.lshift(DEC[b] or 0, 12) + bit32.lshift(DEC[c] or 0, 6) + (DEC[d] or 0)
		if o < outLen then
			buffer.writeu8(out, o, bit32.rshift(v, 16))
		end
		if o + 1 < outLen then
			buffer.writeu8(out, o + 1, bit32.band(bit32.rshift(v, 8), 255))
		end
		if o + 2 < outLen then
			buffer.writeu8(out, o + 2, bit32.band(v, 255))
		end
		o += 3
	end
	return out
end

-- 色相をずらす（色違い）
local function hueShift(r: number, g: number, b: number, deg: number): (number, number, number)
	local c = Color3.fromRGB(r, g, b)
	local h, s, v = c:ToHSV()
	local c2 = Color3.fromHSV((h + deg / 360) % 1, math.min(1, s * 1.1), v)
	return math.floor(c2.R * 255 + 0.5), math.floor(c2.G * 255 + 0.5), math.floor(c2.B * 255 + 0.5)
end

-- アトラス（Roblox にアップロードした大きな画像）。1枚ずつ EditableImage に読みこんで、そこから切り出す
local AtlasMod = Sprites:FindFirstChild("Atlas")
local Atlas = if AtlasMod then require(AtlasMod) else { ids = {}, at = {} }
local sheets = {} -- "グループ|番号" → EditableImage | "loading" | false
local function sheet(group: string, k: number)
	local key = group .. "|" .. k
	while sheets[key] == "loading" do
		task.wait()
	end
	local s = sheets[key]
	if s ~= nil then
		return s or nil
	end
	sheets[key] = "loading"
	local id = Atlas.ids[group] and Atlas.ids[group][k]
	local ok, img = pcall(function()
		return AssetService:CreateEditableImageAsync(Content.fromAssetId(id))
	end)
	if ok and img then
		sheets[key] = img
		return img
	end
	sheets[key] = false
	warn("[MTR] アトラス画像を読めません（" .. key .. " / " .. tostring(id) .. "）：", img)
	return nil
end

-- グループのアトラスを先にまとめて読む（並べて読むので速い）
function Sprite.warm(groups: { string })
	local list = {}
	for _, g in groups do
		for _, id in Atlas.ids[g] or {} do
			table.insert(list, "rbxassetid://" .. id)
		end
	end
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(list)
	end)
end
-- 読んだ絵を画面のすみに小さく（ほぼ透明で）置きっぱなしにする。
-- 使うときに初めて読むと、しばらく荒い（モザイクのような）絵が出るため。技・WARNING・カットインの絵に使う
local keepGui = nil
function Sprite.keep(groups: { string })
	local plr = game:GetService("Players").LocalPlayer
	if not keepGui then
		keepGui = Instance.new("ScreenGui")
		keepGui.Name = "SpriteKeep"
		keepGui.ResetOnSpawn = false
		keepGui.DisplayOrder = -100
		keepGui.IgnoreGuiInset = true
		keepGui.Parent = plr:WaitForChild("PlayerGui")
	end
	local list = {}
	for _, g in groups do
		for _, id in Atlas.ids[g] or {} do
			local nm = "k" .. id
			if not keepGui:FindFirstChild(nm) then
				local l = Instance.new("ImageLabel")
				l.Name = nm
				l.BackgroundTransparency = 1
				l.Size = UDim2.fromOffset(48, 48)
				l.Position = UDim2.fromOffset(0, 0)
				l.ImageTransparency = 0.995
				l.Image = "rbxassetid://" .. id
				l.Parent = keepGui
				table.insert(list, l)
			end
		end
	end
	if #list > 0 then
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(list)
		end)
	end
end
function Sprite.warmEditable(groups: { string })
	local left = 0
	for _, g in groups do
		for k in Atlas.ids[g] or {} do
			left += 1
			task.spawn(function()
				sheet(g, k)
				left -= 1
			end)
		end
	end
	local t0 = os.clock()
	while left > 0 and os.clock() - t0 < 20 do
		task.wait()
	end
end

local shinyMemo = {}
local function fromAtlas(group: string, file: string, flip: boolean, shiny: boolean): (buffer?, number, number)
	local r = Atlas.at[group] and Atlas.at[group][file]
	if not r then
		return nil, 0, 0
	end
	local img = sheet(group, r[1])
	if not img then
		return nil, 0, 0
	end
	local w, h = r[4], r[5]
	local src = img:ReadPixelsBuffer(Vector2.new(r[2], r[3]), Vector2.new(w, h))
	if not flip and not shiny then
		return src, w, h
	end
	local out = buffer.create(w * h * 4)
	for y = 0, h - 1 do
		for x = 0, w - 1 do
			local o = (y * w + x) * 4
			local col = buffer.readu32(src, o)
			if bit32.rshift(col, 24) ~= 0 then
				if shiny then
					local c2 = shinyMemo[col]
					if not c2 then
						local rr, gg, bb = hueShift(bit32.band(col, 255), bit32.band(bit32.rshift(col, 8), 255), bit32.band(bit32.rshift(col, 16), 255), 150)
						c2 = bit32.bor(rr, bit32.lshift(gg, 8), bit32.lshift(bb, 16), bit32.lshift(bit32.rshift(col, 24), 24))
						shinyMemo[col] = c2
					end
					col = c2
				end
				local tx = if flip then w - 1 - x else x
				buffer.writeu32(out, (y * w + tx) * 4, col)
			end
		end
	end
	return out, w, h
end

local rawCache = {}
-- 絵の元データ → RGBA のバッファ
local function decode(name: string, flip: boolean, shiny: boolean): (buffer?, number, number)
	local key = name .. (if flip then "|f" else "") .. (if shiny then "|s" else "")
	local hit = rawCache[key]
	if hit then
		return hit.buf, hit.w, hit.h
	end
	local group, file = string.match(name, "^([^/]+)/(.+)$")
	if group and Atlas.at[group] then
		local buf, aw, ah = fromAtlas(group, file, flip, shiny)
		if buf then
			rawCache[key] = { buf = buf, w = aw, h = ah }
		end
		return buf, aw, ah
	end
	local folder = group and Sprites:FindFirstChild(group)
	local mod = folder and folder:FindFirstChild(file)
	if not mod then
		return nil, 0, 0
	end
	local data = require(mod)
	local w, h = data.w, data.h
	local pal = b64decode(data.p)
	local rle = b64decode(data.d)
	local npal = buffer.len(pal) // 4
	if shiny then
		for i = 0, npal - 1 do
			local r, g, b = buffer.readu8(pal, i * 4), buffer.readu8(pal, i * 4 + 1), buffer.readu8(pal, i * 4 + 2)
			r, g, b = hueShift(r, g, b, 150)
			buffer.writeu8(pal, i * 4, r)
			buffer.writeu8(pal, i * 4 + 1, g)
			buffer.writeu8(pal, i * 4 + 2, b)
		end
	end
	local out = buffer.create(w * h * 4)
	local px = 0
	local total = w * h
	for i = 0, buffer.len(rle) - 2, 2 do
		local cnt = buffer.readu8(rle, i) + 1
		local idx = buffer.readu8(rle, i + 1)
		local col = if idx < npal then buffer.readu32(pal, idx * 4) else 0
		for _ = 1, cnt do
			if px >= total then
				break
			end
			if col ~= 0 then
				local x = px % w
				local y = px // w
				if flip then
					x = w - 1 - x
				end
				buffer.writeu32(out, (y * w + x) * 4, col)
			end
			px += 1
		end
	end
	rawCache[key] = { buf = out, w = w, h = h }
	return out, w, h
end

local imgCache = {}
-- アトラスの絵の場所（画像番号・切り出し位置）。EditableImage を使わずに出せる
local function rectOf(name: string)
	local group, file = string.match(name, "^([^/]+)/(.+)$")
	local r = group and Atlas.at[group] and Atlas.at[group][file]
	local id = r and Atlas.ids[group] and Atlas.ids[group][r[1]]
	if not id then
		return nil
	end
	return { id = id, x = r[2], y = r[3], w = r[4], h = r[5] }
end
Sprite.rectOf = rectOf
-- 色違いの絵（前もって作ってアップロードしたもの：Mon/x → MonS/x）
local function shinyRect(name: string)
	local file = string.match(name, "^Mon/(.+)$")
	return file and rectOf("MonS/" .. file)
end

-- アトラスの絵を普通の画像として貼る（どの端末でも出る）。左右反転は切り出しの幅をマイナスにする
local function applyRect(label: ImageLabel, rc, flip: boolean?)
	label.Image = "rbxassetid://" .. rc.id
	if flip then
		label.ImageRectOffset = Vector2.new(rc.x + rc.w, rc.y)
		label.ImageRectSize = Vector2.new(-rc.w, rc.h)
	else
		label.ImageRectOffset = Vector2.new(rc.x, rc.y)
		label.ImageRectSize = Vector2.new(rc.w, rc.h)
	end
end


-- Content を返す（失敗したら nil）。アトラスの絵は読みこまずに「場所」を返す（あるかどうか・大きさを知るため）
function Sprite.content(name: string, flip: boolean?, shiny: boolean?): (any, number, number)
	if shiny then
		local src = shinyRect(name)
		if src then
			return src, src.w, src.h
		end
	end
	if not shiny then
		local rc = rectOf(name)
		if rc then
			return rc, rc.w, rc.h
		end
	end
	return Sprite.editable(name, flip, shiny)
end

-- EditableImage で作る（色違い・コードに埋めこんだ絵だけ）
function Sprite.editable(name: string, flip: boolean?, shiny: boolean?): (any, number, number)
	local key = name .. (if flip then "|f" else "") .. (if shiny then "|s" else "")
	local c = imgCache[key]
	if c then
		return c.content, c.w, c.h
	end
	local buf, w, h = decode(name, flip == true, shiny == true)
	if not buf then
		imgCache[key] = { content = nil, w = 0, h = 0 }
		return nil, 0, 0
	end
	local content, img = nil, nil
	if Sprite.ok then
		local ok, err = pcall(function()
			img = AssetService:CreateEditableImage({ Size = Vector2.new(w, h) })
			img:WritePixelsBuffer(Vector2.zero, Vector2.new(w, h), buf)
			content = Content.fromObject(img)
		end)
		if not ok then
			Sprite.ok = false
			Sprite.err = tostring(err)
			warn("[MTR] EditableImage が使えません。ゲーム設定→セキュリティ→「メッシュ/画像APIを許可」をオンにしてください：", err)
		end
	end
	imgCache[key] = { content = content, w = w, h = h, img = img }
	return content, w, h
end

-- いらなくなった絵を捨てる（ダンジョンを変えたときの地面など）。prefix で始まる名前を全部
function Sprite.release(prefix: string)
	for k, c in imgCache do
		if string.sub(k, 1, #prefix) == prefix then
			if c.img then
				pcall(function()
					c.img:Destroy()
				end)
			end
			imgCache[k] = nil
		end
	end
	for k in rawCache do
		if string.sub(k, 1, #prefix) == prefix then
			rawCache[k] = nil
		end
	end
	local g = string.match(prefix, "^([^/]+)/")
	if g then
		for k, sh in sheets do
			if string.sub(k, 1, #g + 1) == g .. "|" and typeof(sh) == "Instance" then
				pcall(function()
					sh:Destroy()
				end)
				sheets[k] = nil
			end
		end
	end
end

-- 主人公の見た目：パーツを重ねた1枚の絵にする
-- key = "skin,hair,hc,face,eye,outfit,ot,hat,cape,weapon"（サーバーの Battle.avKey と同じ）
local TINTED = { hoodie = true }
-- 着ぐるみ：帽子の代わりにフードをかぶる。髪はフードの顔の穴（x0,y0,x1,y1）の中だけ出す＝前髪だけ見える
local KIGU = { kbear = { 43, 44, 78, 75 }, kcat = { 43, 40, 78, 74 }, kdino = { 44, 44, 77, 74 }, kbunny = { 44, 42, 77, 75 }, kfrog = { 44, 43, 77, 74 } }
Sprite.KIGU = KIGU
local function kiguOf(key: string)
	return KIGU[string.split(key, ",")[6] or ""]
end
function Sprite.avatarLayers(key: string): { string }
	local p = string.split(key, ",")
	local skin, hair, hc, face, eye, outfit, ot, hat, cape, weapon = p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9], p[10]
	local L = {}
	if cape and cape ~= "none" then
		table.insert(L, "Av/cape_" .. cape)
	end
	-- 後ろ髪（あごより下の髪）は体の後ろ。着ぐるみのときはフードの中なので描かない
	-- 後ろ髪のない髪型（絵がない）は入れない：ないと服屋のカードでアトラスの別の所が切り出されて緑の四角になる
	if not KIGU[outfit] and rectOf("Av/hairb_" .. hair .. "_" .. hc) then
		table.insert(L, "Av/hairb_" .. hair .. "_" .. hc)
	end
	table.insert(L, "Av/body_" .. skin .. "_" .. outfit .. (if TINTED[outfit] then "_" .. ot else ""))
	table.insert(L, "Av/book_" .. (weapon or "novice"))
	table.insert(L, "Av/head_" .. skin)
	table.insert(L, "Av/face_" .. face .. "_" .. eye)
	table.insert(L, "Av/hair_" .. hair .. "_" .. hc)
	if KIGU[outfit] then
		table.insert(L, "Av/hat_" .. outfit)
	elseif hat and hat ~= "none" then
		table.insert(L, "Av/hat_" .. hat)
	end
	return L
end

-- 歩き・待機のポーズ（試作の drawAv と同じずらし方）。body＝体の絵の後ろにつける名前、book＝本のずれ、head＝頭から上のずれ、cape＝マントのずれ
local POSE = {
	i0 = { body = "", book = { 0, 0 }, head = 0, cape = 0 },
	i1 = { body = "", book = { 0, 0 }, head = -1, cape = 0 },
	p1 = { body = "_p1", book = { -1, -1 }, head = -1, cape = -1 },
	p2 = { body = "_p2", book = { -2, -1 }, head = -1, cape = -1 },
	n1 = { body = "_n1", book = { 1, -2 }, head = -1, cape = -1 },
	n2 = { body = "_n2", book = { 2, -2 }, head = -1, cape = -1 },
}
-- 歩き1周（0.4秒を8こま）
Sprite.WALK = { "i0", "p1", "p2", "p1", "i0", "n1", "n2", "n1" }

function Sprite.avatar(key: string, flip: boolean?, pose: string?): (any, number, number)
	pose = pose or "i0"
	local ck = "@av|" .. key .. (if flip then "|f" else "") .. "|" .. pose
	local c = imgCache[ck]
	if c then
		return c.content, 128, 128
	end
	local P = POSE[pose] or POSE.i0
	-- スマホ・タブレットは EditableImage のメモリが少ないので、合成せずにパーツを重ねて出す
	local missing = TOUCH
	if missing then
		return nil, 128, 128
	end
	local out = buffer.create(128 * 128 * 4)
	-- 顔パーツは肌に「乗算」：肌色系の画素を肌の色の比率で暗くする（白目・ハイライト・瞳の色はそのまま。試作の faceMul と同じ）
	local skHex = SKINS[(tonumber(string.split(key, ",")[1]) or 0) + 1] or SKINS[1]
	local skc = Color3.fromHex(skHex)
	local fr, fg, fb = skc.R * 255 / 251, skc.G * 255 / 225, skc.B * 255 / 200
	local function faceMul(v: number): number
		local r, g, b, a = bit32.band(v, 255), bit32.band(bit32.rshift(v, 8), 255), bit32.band(bit32.rshift(v, 16), 255), bit32.rshift(v, 24)
		local mx, mn = math.max(r, g, b), math.min(r, g, b)
		if mn > 228 and mx - mn < 22 then
			return v
		end
		if r >= g and g >= b - 6 then
			r, g, b = math.min(255, math.floor(r * fr)), math.min(255, math.floor(g * fg)), math.min(255, math.floor(b * fb))
			return bit32.bor(r, bit32.lshift(g, 8), bit32.lshift(b, 16), bit32.lshift(a, 24))
		end
		return v
	end
	local kg = kiguOf(key)
	for _, name in Sprite.avatarLayers(key) do
		local dx, dy = 0, 0
		local kind = string.match(name, "^Av/(%a+)_")
		local mul = kind == "face" and skHex ~= SKINS[1]
		-- 着ぐるみのときの髪：穴の四角の中だけ（左右反転なら四角も反転）
		local cx0, cy0, cx1, cy1 = 0, 0, 127, 127
		if kg and kind == "hair" then
			cy0, cy1 = kg[2], kg[4] - 1
			if flip then
				cx0, cx1 = 128 - kg[3], 127 - kg[1]
			else
				cx0, cx1 = kg[1], kg[3] - 1
			end
		end
		if kind == "body" then
			name ..= P.body
		elseif kind == "book" then
			dx, dy = P.book[1], P.book[2]
		elseif kind == "cape" then
			dy = P.cape
		elseif kind == "head" or kind == "face" or kind == "hair" or kind == "hairb" or kind == "hat" then
			dy = P.head
		end
		if flip then
			dx = -dx
		end
		local buf, w, h = nil, 0, 0
		if Sprite.ok then
			buf, w, h = decode(name, flip == true, false)
		end
		if not buf and rectOf(name) then
			missing = true
		end
		if buf and w == 128 and h == 128 then
			if dx == 0 and dy == 0 and cx1 - cx0 == 127 and cy1 - cy0 == 127 then
				for i = 0, 128 * 128 - 1 do
					local v = buffer.readu32(buf, i * 4)
					if v ~= 0 then
						buffer.writeu32(out, i * 4, if mul then faceMul(v) else v)
					end
				end
			else
				for y = math.max(cy0, -dy), math.min(cy1, 127 - dy) do
					local row, orow = y * 128, (y + dy) * 128
					for x = math.max(cx0, -dx), math.min(cx1, 127 - dx) do
						local v = buffer.readu32(buf, (row + x) * 4)
						if v ~= 0 then
							buffer.writeu32(out, (orow + x + dx) * 4, if mul then faceMul(v) else v)
						end
					end
				end
			end
		end
	end
	local content, img = nil, nil
	if Sprite.ok and not missing then
		pcall(function()
			img = AssetService:CreateEditableImage({ Size = Vector2.new(128, 128) })
			img:WritePixelsBuffer(Vector2.zero, Vector2.new(128, 128), out)
			content = Content.fromObject(img)
		end)
	end
	imgCache[ck] = { content = content, w = 128, h = 128, img = img }
	return content, 128, 128
end

-- 重ねて出すとき用：顔は肌の色に乗算ずみの絵（tools/face_skins.py の face_*_s1〜5）に置きかえる
function Sprite.layerNames(key: string): { string }
	local names = Sprite.avatarLayers(key)
	local sk = tonumber(string.split(key, ",")[1]) or 0
	if sk > 0 then
		for i, n in names do
			if string.match(n, "^Av/face_") and rectOf(n .. "_s" .. sk) then
				names[i] = n .. "_s" .. sk
			end
		end
	end
	return names
end

-- EditableImage が使えないとき：パーツを1枚ずつ重ねた ImageLabel で出す
local function avatarLayers(label: ImageLabel, key: string, flip: boolean?, pose: string?)
	local P = POSE[pose or "i0"] or POSE.i0
	local box = label:FindFirstChild("AvLayers")
	if not box then
		box = Instance.new("Frame")
		box.Name = "AvLayers"
		box.BackgroundTransparency = 1
		box.Size = UDim2.fromScale(1, 1)
		box.Parent = label
	end
	local names = Sprite.layerNames(key)
	-- 着ぐるみの着脱で重なり順が変わるので作り直す
	local kgOn = kiguOf(key) ~= nil
	if box:GetAttribute("kg") ~= kgOn then
		box:ClearAllChildren()
		box:SetAttribute("kg", kgOn)
	end
	for i, name in names do
		local dx, dy = 0, 0
		local kind = string.match(name, "^Av/(%a+)_")
		if kind == "body" then
			name ..= P.body
		elseif kind == "book" then
			dx, dy = P.book[1], P.book[2]
		elseif kind == "cape" then
			dy = P.cape
		elseif kind == "head" or kind == "face" or kind == "hair" or kind == "hairb" or kind == "hat" then
			dy = P.head
		end
		if flip then
			dx = -dx
		end
		local l = box:FindFirstChild("L" .. i, true) :: ImageLabel?
		if not l then
			l = Instance.new("ImageLabel")
			l.Name = "L" .. i
			l.BackgroundTransparency = 1
			l.ResampleMode = Enum.ResamplerMode.Pixelated
			l.ZIndex = label.ZIndex
		end
		local rc = rectOf(name)
		if rc then
			applyRect(l, rc, flip)
			l.Visible = true
		else
			l.Visible = false
		end
		-- 着ぐるみの髪：顔の穴の四角で切りぬく
		local kg = if kind == "hair" then kiguOf(key) else nil
		local clip = box:FindFirstChild("K" .. i)
		if kg then
			if not clip then
				clip = Instance.new("Frame")
				clip.Name = "K" .. i
				clip.BackgroundTransparency = 1
				clip.ClipsDescendants = true
				clip.ZIndex = label.ZIndex
				clip.Parent = box
			end
			local x0 = if flip then 128 - kg[3] else kg[1]
			local w, h = kg[3] - kg[1], kg[4] - kg[2]
			clip.Position = UDim2.fromScale((x0 + dx) / 128, (kg[2] + dy) / 128)
			clip.Size = UDim2.fromScale(w / 128, h / 128)
			l.Size = UDim2.fromScale(128 / w, 128 / h)
			l.Position = UDim2.fromScale(-x0 / w, -kg[2] / h)
			l.Parent = clip
		else
			if clip then
				l.Parent = box
				clip:Destroy()
			end
			l.Size = UDim2.fromScale(1, 1)
			l.Position = UDim2.fromScale(dx / 128, dy / 128)
			l.Parent = box
		end
	end
	for _, c in box:GetChildren() do
		local n = tonumber(string.match(c.Name, "^[LK](%d+)$"))
		if n and n > #names then
			c:Destroy()
		end
	end
end

function Sprite.applyAvatar(label: ImageLabel, key: string, flip: boolean?, pose: string?)
	local content = Sprite.avatar(key, flip, pose)
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	if content then
		local box = label:FindFirstChild("AvLayers")
		if box then
			box:Destroy()
		end
		label.ImageContent = content
		label.BackgroundTransparency = 1
	elseif rectOf("Av/head_0") or next(Atlas.at.Av or {}) then
		label.Image = ""
		label.BackgroundTransparency = 1
		avatarLayers(label, key, flip, pose)
	else
		label.BackgroundTransparency = 0.3
		label.BackgroundColor3 = Color3.fromRGB(240, 200, 160)
	end
end

-- ImageLabel に絵をはる。sizeK＝絵1ドットの大きさ（ピクセル）
-- モンスターの絵はもともと左向き。右向きに描かれている絵はここに入れて、反転を逆にする（歩く向きと顔の向きをそろえる）
local MON_RIGHT = { golem_Fire = true, golem_Water = true, golem_Grass = true, golem_Light = true, golem_Dark = true }
function Sprite.apply(label: ImageLabel, name: string, flip: boolean?, shiny: boolean?)
	local mk = string.match(name, "^Mon%a*/(.+)$")
	if mk and MON_RIGHT[mk] then
		flip = not flip
	end
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	local rc = rectOf(name)
	local src = if shiny then shinyRect(name) else nil
	if src then
		applyRect(label, src, flip)
		label.ImageColor3 = Color3.new(1, 1, 1)
		label.BackgroundTransparency = 1
		return src.w, src.h
	end
	if rc then
		-- アイコン・たまごの縦長／横長の絵は、四角い枠でもつぶれないように縦横の比をたもつ
		if rc.w ~= rc.h and label.ScaleType == Enum.ScaleType.Stretch then
			local g = string.match(name, "^([^/]+)/")
			if g == "Icon" or (g == "Misc" and string.sub(name, 1, 9) == "Misc/egg_") then
				label.ScaleType = Enum.ScaleType.Fit
			end
		end
		local content = nil
		if shiny then
			content = Sprite.editable(name, flip, true)
		end
		if content then
			label.ImageRectOffset = Vector2.zero
			label.ImageRectSize = Vector2.zero
			label.ImageContent = content
		else
			applyRect(label, rc, flip)
			-- 色違いが作れない端末では、少し色をつけて区別する
			label.ImageColor3 = if shiny then Color3.fromRGB(255, 215, 150) else Color3.new(1, 1, 1)
		end
		label.BackgroundTransparency = 1
		return rc.w, rc.h
	end
	local content, w, h = Sprite.editable(name, flip, shiny)
	if content then
		label.ImageRectOffset = Vector2.zero
		label.ImageRectSize = Vector2.zero
		label.ImageContent = content
		label.BackgroundTransparency = 1
	else
		label.BackgroundTransparency = 0.3
		label.BackgroundColor3 = Color3.fromRGB(120, 200, 120)
	end
	return w, h
end

function Sprite.new(name: string, flip: boolean?, shiny: boolean?): ImageLabel
	local l = Instance.new("ImageLabel")
	l.BackgroundTransparency = 1
	l.BorderSizePixel = 0
	Sprite.apply(l, name, flip, shiny)
	return l
end

-- 先に読みこんでおく（固まりを散らす）
function Sprite.preload(names: { string })
	for i, n in names do
		Sprite.content(n)
		if i % 2 == 0 then
			task.wait()
		end
	end
end

return Sprite

"""クライアントの モジュールを 1つの スクリプトに まとめて、クラウド（サーバー）で うごかせるようにする。
LocalPlayer は 偽物に おきかえる。使い方: python3 tests/client_bundle.py tests/client_tests.luau > build/client_bundle.luau"""
import os, re, sys
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'src', 'client', 'Controllers')
mods = ['Style', 'ArtLoad', 'Portrait', 'FxTheme', 'PoseKeys', 'PoseTypes', 'PoseLow', 'PoseDuck', 'PoseRice', 'PoseShow', 'Pose', 'ClothFX', 'MoveFX', 'RichFX', 'ClockFX', 'OniFX', 'HeroineFX', 'LowFX', 'UltShow', 'DuckFX', 'RiceFX', 'ItemFX', 'PetFX', 'EvoFX', 'KoFX', 'RaidFX', 'HazardFX', 'Replay', 'ClanUI', 'DiamondUI', 'AvatarUI', 'DailyUI', 'NewYearDeco', 'EventUI', 'ResultUI', 'WeekUI', 'AdminUI', 'AdminFX', 'RainUI', 'ClubFX', 'MasteryUI', 'RaidUI', 'FarmUI', 'PracticeUI', 'TutorialUI', 'GuideUI', 'IntroUI', 'SlimeFX', 'FXController', 'CameraController', 'GachaUI', 'ShopUI', 'PassUI', 'OfferUI', 'NewsUI', 'PetUI', 'BattleUI', 'UIController', 'FighterController']
out = ['local __M, __C = {}, {}', 'local function __noop(...) end',
       'local function __req(n) if __C[n] == nil then __C[n] = __M[n]() end return __C[n] end',
       'local __PG = Instance.new("Folder"); __PG.Name = "PlayerGui"; __PG.Parent = workspace',
       'local __AT = Instance.new("Folder")',
       'local __LP = setmetatable({ UserId = 1, Name = "Tester", DisplayName = "Tester", Character = nil, CharacterAdded = Instance.new("BindableEvent").Event, SetAttribute = function(_, k, v) __AT:SetAttribute(k, v) end, GetAttribute = function(_, k) return __AT:GetAttribute(k) end, GetAttributeChangedSignal = function(_, k) return __AT:GetAttributeChangedSignal(k) end }, { __index = function(t, k) if k == "WaitForChild" or k == "FindFirstChild" then return function(_, n) if n == "PlayerGui" then return __PG end return nil end end return nil end })']
# 画面に さわらない 大きな データは 保存した 版の 中の ものを そのまま つかう（1つの スクリプトは 1MB まで）
FX = ['MoveFX', 'RichFX', 'ClockFX', 'OniFX', 'HeroineFX', 'LowFX', 'UltShow', 'DuckFX', 'RiceFX', 'EvoFX']
PLACE = ['ClothFX', 'PoseKeys', 'PoseTypes', 'PoseLow', 'PoseDuck', 'PoseRice', 'NewYearDeco', 'FxTheme', 'AdminFX', 'ClubFX', 'KoFX', 'ItemFX', 'Replay'] + ([] if os.environ.get('PREVIEW') and 'ui_' not in sys.argv[1] else ['HazardFX', 'PoseShow']) + (FX if 'ui_' in sys.argv[1] else [] if os.environ.get('PREVIEW') else ['Style', 'WeekUI', 'ClanUI', 'AdminUI', 'RainUI', 'ShopUI', 'RaidUI', 'GuideUI', 'MasteryUI', 'EventUI', 'DailyUI', 'PracticeUI', 'TutorialUI', 'Portrait', 'IntroUI', 'DiamondUI', 'NewsUI', 'OfferUI', 'PetUI', 'BattleUI'])  # 画面の 絵を とる ときは Style も 画面の 大きさを さしかえる
for n in mods:
    if n in PLACE:
        out.append(f'__M["{n}"] = function() return require(game:GetService("StarterPlayer").StarterPlayerScripts.Controllers.{n}) end')
        continue
    s = open(os.path.join(ROOT, n + '.luau'), encoding='utf-8').read()
    s = s.replace('Players.LocalPlayer', '__LP')
    s = re.sub(r'require\(script\.Parent:WaitForChild\("(\w+)"\)\)', r'__req("\1")', s)
    s = s.replace('--!strict', '')
    s = s.replace('ContextActionService:BindAction(', '__noop(').replace('ContextActionService:UnbindAction(', '__noop(')
    s = s.replace('RunService.RenderStepped', 'RunService.Heartbeat')  # サーバーでは RenderStepped が つかえない
    out.append(f'__M["{n}"] = function()\n{s}\nend')
# ClientInit も モジュールとして（ネットは 偽物）
ci = open(os.path.join(ROOT, '..', 'ClientInit.client.luau'), encoding='utf-8').read()
ci = ci.replace('Players.LocalPlayer', '__LP').replace('--!strict', '')
ci = re.sub(r'require\(Controllers:WaitForChild\("(\w+)"\)\)', r'__req("\1")', ci)
ci = ci.replace('script.Parent:WaitForChild("Controllers")', 'nil')
ci = ci.replace('RemoteRegistry.client()', '__fakeNet')
ci = ci.replace('RunService.RenderStepped', 'RunService.Heartbeat')
ci = ci.replace('game:GetService("ScriptContext").Error', 'Instance.new("BindableEvent").Event')
out.append('local __fakeNet = { handlers = {}, sent = {} }\nfunction __fakeNet:on(n, fn) self.handlers[n] = fn end\nfunction __fakeNet:send(n, ...) table.insert(self.sent, n) end\nfunction __fakeNet:invoke(n, ...) return { ok = false, err = "FAKE" } end')
out.append(f'__M["ClientInit"] = function()\n{ci}\nreturn ctx\nend')
lo = open(os.path.join(ROOT, '..', '..', 'first', 'Loading.client.luau'), encoding='utf-8').read().replace('Players.LocalPlayer', '__LP').replace('--!strict', '')
out.append(f'__M["Loading"] = function()\n{lo}\nend')
out.append(open(sys.argv[1], encoding='utf-8').read())
# クラウドの 上限（1MB）に おさめる：行ぜんぶが コメントの 行と、行の あたまの 空白を けずる
t = re.sub(r'(?m)^[ \t]*(--(?!\[).*)?\n', '', re.sub(r'(?m)^[ \t]+', '', '\n'.join(out)))
# 行の うしろの コメントも（まえに 文字列の 印が きちんと とじて いる 行だけ）
t = re.sub(r'(?m)^([^"\'`\n]*(?:"[^"\\\n]*"[^"\'`\n]*)*?)[ \t]+--(?!\[)[^\n]*$', r'\1', t)
# 文字列の ない 行は、記号の まわりの 空白も けずる（意味は かわらない）
t = '\n'.join(l if re.search(r'["\'`\[\]]', l) else re.sub(r' ?(==|~=|<=|>=|\+=|-=|\*=|/=|[=+*/,{}()<>]) ?', r'\1', l) for l in t.split('\n'))
print(t)

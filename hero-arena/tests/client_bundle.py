"""クライアントの モジュールを 1つの スクリプトに まとめて、クラウド（サーバー）で うごかせるようにする。
LocalPlayer は 偽物に おきかえる。使い方: python3 tests/client_bundle.py tests/client_tests.luau > build/client_bundle.luau"""
import os, re, sys
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'src', 'client', 'Controllers')
mods = ['Style', 'Pose', 'MoveFX', 'FXController', 'CameraController', 'UIController', 'FighterController']
out = ['local __M, __C = {}, {}',
       'local function __req(n) if __C[n] == nil then __C[n] = __M[n]() end return __C[n] end',
       'local __PG = Instance.new("Folder"); __PG.Name = "PlayerGui"; __PG.Parent = workspace',
       'local __LP = setmetatable({ UserId = 1, Name = "Tester", DisplayName = "Tester", Character = nil, CharacterAdded = Instance.new("BindableEvent").Event }, { __index = function(t, k) if k == "WaitForChild" or k == "FindFirstChild" then return function(_, n) if n == "PlayerGui" then return __PG end return nil end end return nil end })']
for n in mods:
    s = open(os.path.join(ROOT, n + '.luau'), encoding='utf-8').read()
    s = s.replace('Players.LocalPlayer', '__LP')
    s = re.sub(r'require\(script\.Parent:WaitForChild\("(\w+)"\)\)', r'__req("\1")', s)
    s = s.replace('--!strict', '')
    s = s.replace('RunService.RenderStepped', 'RunService.Heartbeat')  # サーバーでは RenderStepped が つかえない
    out.append(f'__M["{n}"] = function()\n{s}\nend')
out.append(open(sys.argv[1], encoding='utf-8').read())
print('\n'.join(out))

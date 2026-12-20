"""ServerInit を そのまま クラウドで うごかし、末尾に テストを つなげる。
使い方: python3 tests/serverinit_bundle.py tests/serverinit_tests.luau > build/si_bundle.luau"""
import os, sys
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'src', 'server')
s = open(os.path.join(ROOT, 'ServerInit.server.luau'), encoding='utf-8').read()
s = s.replace('script.Parent:WaitForChild("Services")', 'game:GetService("ServerScriptService"):WaitForChild("Services")')
s = s.replace('--!strict', '')
print('local __logErr = {}\ngame:GetService("LogService").MessageOut:Connect(function(m, t) if t ~= Enum.MessageType.MessageOutput then table.insert(__logErr, m) end end)')
print('local __body = function()')
print(s)
print(open(sys.argv[1], encoding='utf-8').read())
print('end\nreturn __body()')

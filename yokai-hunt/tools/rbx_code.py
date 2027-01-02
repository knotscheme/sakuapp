"""コードの値を出す（rbx/src/server/Codes.luau に貼る）。python3 tools/rbx_code.py ABCD-EFGH-JKLM　コードそのものは、公開の場所に書かない"""
import hashlib, re, sys
d = b'magagari'+re.sub(r'[^A-Z0-9]', '', sys.argv[1].upper()).encode()
for _ in range(300): d = hashlib.sha256(d).digest()
print(d.hex())

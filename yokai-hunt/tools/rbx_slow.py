"""変わった物を1つずつ上げ、審査に通ったのを見てから次へ進む。python3 tools/rbx_slow.py 名前…（絵は送る前に必ず目で見る）"""
import json, os, sys, time, rbx_upload as U
no = [k for k in sys.argv[1:] if U.held(k)]
if no: sys.exit(f'止めてある物が入っている。何も送らない：{no}（tools/rbx_hold.json）')
for k in sys.argv[1:]:
    n, v = U.up(f'{U.A}/{k}'); U.ids[n] = v; json.dump(U.ids, open(U.DB, 'w'), indent=0, sort_keys=True)
    for _ in range(40):
        s = U.req('GET', U.API+f'assets/{v["id"]}').get('moderationResult', {}).get('moderationState', '?')
        if s in ('Approved', 'Rejected'): break
        time.sleep(3)
    print(k, s, flush=True)
    if s != 'Approved': sys.exit('ここで止める')

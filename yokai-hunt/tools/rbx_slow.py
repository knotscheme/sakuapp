"""変わった物を1つずつ上げ、審査に通ったのを見てから次へ進む。python3 tools/rbx_slow.py 名前…（絵は送る前に必ず目で見る）"""
import json, os, signal, subprocess, sys, time, rbx_upload as U
signal.signal(signal.SIGTERM, lambda *_: sys.exit("外から止められた"))      # 途中で止められても、番号帳は書く
no = [k for k in sys.argv[1:] if U.held(k)]
if no: sys.exit(f'止めてある物が入っている。何も送らない：{no}（tools/rbx_hold.json）')
LOG = '/tmp/rbx_sent.json'      # 送るたびの控え（保管庫の外）。記録の本体は、15 枚ごとと終わりに書いて push する
def keep(): json.dump(U.ids, open(U.DB, 'w'), indent=0, sort_keys=True); subprocess.run(['bash', f'{U.ROOT}/tools/save.sh', '送った絵の番号を保存'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
try:
    for i, k in enumerate(sys.argv[1:], 1):
        n, v = U.up(f'{U.A}/{k}'); U.ids[n] = v; json.dump(U.ids, open(LOG, 'w'), indent=0, sort_keys=True); s = '?'
        for _ in range(300):      # 審査は長い時で数分。15分まで待つ
            s = U.req('GET', U.API+f'assets/{v["id"]}').get('moderationResult', {}).get('moderationState', '?')
            if s in ('Approved', 'Rejected'): break
            time.sleep(3)
        print(k, s, flush=True)
        if s != 'Approved': sys.exit('ここで止める')
        if i % 15 == 0: keep()
finally: keep()

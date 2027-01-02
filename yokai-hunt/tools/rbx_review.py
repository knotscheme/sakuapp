"""上げた素材の審査の結果を見る（読むだけ）。python3 tools/rbx_review.py [名前の一部…]"""
import json, sys, collections
from concurrent.futures import ThreadPoolExecutor
from rbx_upload import req, API, ids
ks = [k for k in sorted(ids) if len(sys.argv) < 2 or any(a in k for a in sys.argv[1:])]
def see(k):
    try: return k, req('GET', API+f'assets/{ids[k]["id"]}').get('moderationResult', {}).get('moderationState', '?')
    except Exception as e: return k, str(e)[-120:]
with ThreadPoolExecutor(4) as ex: r = list(ex.map(see, ks))
print(collections.Counter(v for _, v in r))
for k, v in r:
    if v not in ('Approved', 'MODERATION_STATE_APPROVED'): print(k, ids[k]['id'], v)

"""レイドの 素材：アイコンを 切りぬき、キービジュアルを ちぢめる。
使い方（hero-arena フォルダで）: python3 -I tools/cut_raid.py"""
import os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cut_sheet import cut_array

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'art')


def raw(n):
    return np.array(Image.open(os.path.join(ROOT, 'raw', n + '.png')).convert('RGB'))


def save(im, name, size=512):
    w, h = im.size
    side = int(max(w, h) * 1.04)
    sq = Image.new('RGBA', (side, side), (0, 0, 0, 0))
    sq.paste(im, ((side - w) // 2, (side - h) // 2))
    sq.resize((size, size), Image.LANCZOS).save(os.path.join(ROOT, name + '.png'))
    print('saved', name)


save(cut_array(raw('raid_gate'), square=False, holes=False), 'raid_gate')
save(cut_array(raw('raid_medal'), square=False, holes=True), 'raid_medal')
faces = raw('raid_faces')
w = faces.shape[1]
for i, n in enumerate(['gigarock', 'gigaice', 'nullmech']):
    part = faces[:, i * w // 3:(i + 1) * w // 3]
    save(cut_array(np.ascontiguousarray(part), square=False, holes=True), 'raid_face_' + n)
for n in ['gigarock', 'gigaice', 'nullmech']:
    Image.open(os.path.join(ROOT, 'raw', 'raid_key_' + n + '.png')).convert('RGB').resize((1024, 576), Image.LANCZOS).save(os.path.join(ROOT, 'raid_key_' + n + '.png'))
    print('saved key', n)

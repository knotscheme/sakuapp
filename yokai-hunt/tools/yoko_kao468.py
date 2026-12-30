"""顔の 468 点の目印を、絵から取る（mediapipe の顔の目印。骨格の決まった場所を、向きが違っても同じ番号で返す）。python yoko_kao468.py 型.task 出力.npz 絵…"""
import sys, numpy as np, cv2, mediapipe as mp
from mediapipe.tasks.python import vision, BaseOptions
D = vision.FaceLandmarker.create_from_options(vision.FaceLandmarkerOptions(base_options=BaseOptions(model_asset_path=sys.argv[1]), num_faces=1, min_face_detection_confidence=.2, min_face_presence_confidence=.2)); o = {}
for f in sys.argv[3:]:
    i = cv2.imread(f); r = D.detect(mp.Image(image_format=mp.ImageFormat.SRGB, data=cv2.cvtColor(i, cv2.COLOR_BGR2RGB)))
    if not r.face_landmarks: print(f, '顔が見つからない'); continue
    o[f.split('/')[-1][:-4]] = np.array([[p.x*i.shape[1], p.y*i.shape[0], p.z*i.shape[1]] for p in r.face_landmarks[0]])[:468]
np.savez(sys.argv[2], **o); print('見つかった', len(o))

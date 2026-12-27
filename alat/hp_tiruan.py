# Membuat gambar kamera dan arah sensor seperti yang dikirim HP Android asli.
import numpy as np, cv2, json
from scipy.spatial.transform import Rotation as R
P = cv2.imread(r'E:\LaskarSinar\game\uji\tempat.jpg')
H, W = P.shape[:2]
w, h, fov = 1280, 720, 65.0
def basis(yaw, pitch, roll):
    return (R.from_rotvec([0, yaw, 0]) * R.from_rotvec([pitch, 0, 0]) * R.from_rotvec([0, 0, roll])).as_matrix()
def gambar(B):
    t = np.tan(np.radians(fov) / 2)
    x, y = np.meshgrid((np.arange(w) + .5) / w * 2 - 1, 1 - (np.arange(h) + .5) / h * 2)
    d = np.stack([x * t, y * t * h / w, -np.ones_like(x)], -1) @ B.T
    d /= np.linalg.norm(d, axis=-1, keepdims=True)
    u = (np.arctan2(d[..., 0], -d[..., 2]) / (2 * np.pi) + .5) * W - .5
    v = np.arccos(np.clip(d[..., 1], -1, 1)) / np.pi * H - .5
    return cv2.remap(P, u.astype(np.float32), v.astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP)
D = []
for i, (yaw, pitch, roll) in enumerate([(0, 0, 0), (0.5, 0.15, 0), (-0.7, -0.1, 0.3), (2.4, 0.05, -0.25)]):
    im = gambar(basis(yaw, pitch, roll))
    c = cv2.cvtColor(im, cv2.COLOR_BGR2YCrCb)
    s = cv2.resize(c, (w // 2, h // 2), interpolation=cv2.INTER_AREA)
    c[..., 0].tofile(r'E:\LaskarSinar\uji\hp\%d_y.raw' % i)
    np.stack([s[..., 2], s[..., 1]], -1).tofile(r'E:\LaskarSinar\uji\hp\%d_uv.raw' % i)
    # dunia HP: Z ke atas, arah mendatar sembarang (di sini berselisih 1,1 radian)
    B = basis(yaw + 1.1, pitch, roll)
    ke = lambda v: np.array([v[0], -v[2], v[1]])
    kanan, atas, belakang = ke(B[:, 0]), ke(B[:, 1]), ke(B[:, 2])
    M = np.stack([atas, -kanan, belakang], 1)      # sumbu x, y, z HP saat dipegang mendatar
    assert abs(np.linalg.det(M) - 1) < 1e-9
    D.append(dict(yaw=yaw, pitch=pitch, roll=roll, q=R.from_matrix(M).as_quat().tolist()))
json.dump(D, open(r'E:\LaskarSinar\uji\hp\arah.json', 'w'))

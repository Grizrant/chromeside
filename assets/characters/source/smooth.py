"""Smooths the chest of women's clothes, so that they lie over the body like cloth and show no relief of it.
Last step after an export, split.py and share.py, on the finished files (needs numpy), from assets/characters:
python3 source/smooth.py player/female_top_*.glb, and the same for every other woman (once per export; twice does no harm).
The front of each surface is replaced by one even curve (a polynomial in x and y) that keeps the size and the outline."""
import sys, json, struct, numpy as np
# lies on top of the cloth, and keeps its shape
LOOSE = ("Neon", "Crossed straps", "Pearls", "Jersey number", "Uniform chest pockets", "Uniform pocket flaps", "Skin", "Stethoscope")
# worn under something open, which hides the middle: stays as it is
UNDER = ("Tank top", "Silk blouse")
OVER = ("jacket", "coat", "Overcoat")
INNER, OUTER, DEGREE, MOST = .085, .12, 4, .035

def terms(x, y):
    return np.stack([x ** i * y ** k for i in range(DEGREE + 1) for k in range(DEGREE + 1 - i)], 1)

def slopes(x, y):
    """How terms() change along x and along y."""
    pairs = [(i, k) for i in range(DEGREE + 1) for k in range(DEGREE + 1 - i)]
    return (np.stack([i * x ** max(i - 1, 0) * y ** k for i, k in pairs], 1), np.stack([k * x ** i * y ** max(k - 1, 0) for i, k in pairs], 1))

def chest(j):
    """The middle of each side of the chest: how far out and how high, from the bones."""
    parent = {c: i for i, n in enumerate(j['nodes']) for c in n.get('children', [])}
    def up(name):
        i = next(i for i, n in enumerate(j['nodes']) if n.get('name') == name)
        at = np.zeros(3)
        while i is not None:
            n = j['nodes'][i]
            x, y, z, w = n.get('rotation', [0, 0, 0, 1])
            u = np.array([x, y, z])
            at = at * n.get('scale', [1, 1, 1])
            at = at + 2 * np.cross(u, np.cross(u, at) + w * at) + np.array(n.get('translation', [0, 0, 0]))
            i = parent.get(i)
        return at[1]
    low, high = up('Spine2'), up('Neck')
    return .275 * (high - low), low + .255 * (high - low)

def run(path):
    b = bytearray(open(path, 'rb').read())
    n = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + n])
    A, V = j['accessors'], j['bufferViews']

    def view(i):
        a = A[i]
        v = V[a['bufferView']]
        c = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}[a['type']]
        t = {5123: '<u2', 5125: '<u4', 5126: '<f4'}[a['componentType']]
        assert v.get('byteStride', c * np.dtype(t).itemsize) == c * np.dtype(t).itemsize and 'sparse' not in a
        return np.frombuffer(b, t, a['count'] * c, 28 + n + v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, c)

    AT = chest(j)
    names = [m['name'] for m in j['materials']]
    layers = any(n.endswith(OVER) for n in names)
    for m in j['meshes']:
        for p in m['primitives']:
            name = j['materials'][p['material']]['name']
            if name.startswith(LOOSE) or any(w in name for w in LOOSE) or (layers and name in UNDER):
                continue
            allP, allN = view(p['attributes']['POSITION']), view(p['attributes']['NORMAL'])
            used, F = np.unique(view(p['indices']), return_inverse=True) # materials may share one list of points
            F = F.reshape(-1, 3)
            P, N = allP[used], allN[used]
            allU = view(p['attributes']['TEXCOORD_0']) if 'TEXCOORD_0' in p['attributes'] else None
            q, inv = np.unique(np.round(P, 5), axis=0, return_inverse=True)
            inv = inv.ravel()
            f = inv[F]
            X = q.astype(float).copy()
            on = np.zeros_like(X)
            np.add.at(on, inv, N.astype(float))
            on /= np.linalg.norm(on, axis=1, keepdims=True) + 1e-12
            area = np.linalg.norm(np.cross(X[f[:, 1]] - X[f[:, 0]], X[f[:, 2]] - X[f[:, 0]]), axis=1)
            av = np.zeros(len(q))
            for k in range(3):
                np.add.at(av, f[:, k], area)
            w = np.zeros(len(q))
            nn = on.copy()
            uv = allU[used].astype(float) if allU is not None else None
            moved = 0.0
            for side in (-1, 1):
                x, y = X[:, 0] * side - AT[0], X[:, 1] - AT[1]
                r = np.hypot(x, y)
                near = (r < OUTER) & (X[:, 2] > .04) & (X[:, 0] * side > -.01)
                fit = near & (on[:, 2] > .1)
                if fit.sum() < 40:
                    continue
                T = terms(x / OUTER, y / OUTER)
                a = np.sqrt(av)
                for _ in range(3): # what sticks out of the curve or sinks below it counts less each time
                    c = np.linalg.lstsq(T[fit] * a[fit, None], X[fit, 2] * a[fit], rcond=None)[0]
                    off = np.clip(T @ c - X[:, 2], -MOST, MOST)
                    a = np.sqrt(av) / (1 + (off / .004) ** 2)
                facing = np.maximum(np.clip((on[:, 2] + .1) / .4, 0, 1), np.clip((INNER - r) / .02, 0, 1)) # folds in the middle too
                s = np.clip((OUTER - r) / (OUTER - INNER), 0, 1) * near * facing
                s = s * s * (3 - 2 * s)
                if layers: # the edges of the opening stay with what is under them
                    s = s * np.clip((X[:, 0] * side - .035) / .03, 0, 1)
                X[:, 2] += (off + (.004 if layers else .001)) * s
                moved = max(moved, float(np.abs((off * s)).max()))
                w = np.maximum(w, s)
                dx, dy = slopes(x / OUTER, y / OUTER)
                even = np.stack([-(dx @ c) / OUTER * side, -(dy @ c) / OUTER, np.ones(len(X))], 1)
                even /= np.linalg.norm(even, axis=1, keepdims=True)
                nn = nn * (1 - s[:, None]) + even * s[:, None]
                if uv is None:
                    continue
                # the weave narrows to a point on the body, which draws a ring: spread it evenly as well
                on_it = fit[inv]
                L = T[inv][:, [t for t, (i, k) in enumerate((i, k) for i in range(DEGREE + 1) for k in range(DEGREE + 1 - i)) if i + k <= 2]]
                a = np.sqrt(av[inv])
                for _ in range(4):
                    c2 = np.linalg.lstsq(L[on_it] * a[on_it, None], uv[on_it] * a[on_it, None], rcond=None)[0]
                    miss = np.linalg.norm(L @ c2 - uv, axis=1)
                    usual = np.median(miss[on_it]) + 1e-6
                    a = np.sqrt(av[inv]) / (1 + (miss / (3 * usual)) ** 2)
                spread = s[inv] * (miss < 25 * usual) # another piece of the picture is left alone
                uv += (L @ c2 - uv) * spread[:, None]
            if w.max() <= 0:
                continue
            nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-12
            hit = w[inv] > 0
            allP[used[hit]] = X[inv][hit]
            allN[used[hit]] = nn[inv][hit]
            if uv is not None:
                allU[used[hit]] = uv[hit]
            print("%s: %s, %d points, up to %.1f mm" % (path.split('/')[-1], name, (w > 0).sum(), moved * 1000))
    open(path, 'wb').write(b)

for path in sys.argv[1:]:
    run(path)

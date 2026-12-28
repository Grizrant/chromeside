"""Smooths the chest of women's clothes, so that they lie over the body like cloth and show no relief of it.
Last step after an export, split.py and share.py, on the finished files (needs numpy), from assets/characters:
python3 source/smooth.py full player/female_top_*.glb, and without the word full for every other woman (once per export; twice does no harm).
The word full is for the player, whose chest is fuller: a wider and lower place is smoothed.
The front of each surface is replaced by one even curve (a polynomial in x and y) that keeps the size and the outline."""
import sys, json, struct, numpy as np
# lies on top of the cloth, and keeps its shape
LOOSE = ("Neon", "Crossed straps", "Pearls", "Jersey number", "Uniform chest pockets", "Uniform pocket flaps", "Skin", "Stethoscope")
# worn under something open, which hides the middle: stays as it is
UNDER = ("Tank top", "Silk blouse")
OVER = ("jacket", "coat", "Overcoat")
FULL = "full" in sys.argv
INNER, OUTER, DEGREE, MOST = (.09, .135, 4, .04) if FULL else (.085, .12, 4, .035)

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
    return .275 * (high - low), low + .255 * (high - low) - (.018 if FULL else 0)

def rim(X, f):
    """How far each point is from an open edge of the cloth."""
    e, count = np.unique(np.sort(np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1), axis=0, return_counts=True)
    edge = X[np.unique(e[count == 1])]
    return np.array([np.sqrt(((edge - x) ** 2).sum(1).min()) for x in X]) if len(edge) else np.ones(len(X))

def tuck(P, cloth, normal, AT):
    """Skin that comes through the cloth goes behind it, further under the chest, where its triangles are large."""
    for i in np.where((np.abs(P[:, 0]) < .2) & (np.abs(P[:, 1] - AT[1]) < .2) & (P[:, 2] > 0))[0]:
        d = P[i] - cloth
        near = np.argsort((d ** 2).sum(1))[:4]
        out = (d[near] * normal[near]).sum(1)
        aside = np.linalg.norm(d[near] - out[:, None] * normal[near], axis=1)
        if aside.min() < .03 and -.02 < out.mean() < .04:
            deep = .02 if P[i, 1] < AT[1] + .05 else .005
            P[i] -= normal[near].mean(0) * (out.mean() + deep)

def settle(P, F, cloth, normal):
    """Each bead on its own down, or up, to the cloth under it."""
    q, same = np.unique(np.round(P, 5), axis=0, return_inverse=True)
    F = same.ravel()[F]
    group = np.arange(len(q))
    while True:
        low = np.minimum.reduce([group[F[:, k]] for k in range(3)])
        was = group.copy()
        for k in range(3):
            np.minimum.at(group, F[:, k], low)
        if (was == group).all():
            break
    front = cloth[normal[:, 2] > .2]
    of = group[same.ravel()]
    for g in np.unique(of):
        me = of == g
        at = P[me].mean(0)
        d = np.linalg.norm(front[:, :2] - at[:2], axis=1)
        k = np.argsort(d)[:6]
        if d[k[0]] < .03:
            P[me, 2] += np.sort(front[k, 2])[-3] + .003 - at[2]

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
    clothes = []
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
            hold = np.clip((rim(X, f) - .012) / .03, 0, 1) if FULL and name == "Tank top" else 1.0 # the armholes stay on the skin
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
                facing = np.maximum(np.clip((on[:, 2] + .1) / .4, 0, 1), np.clip(((.055 if FULL else INNER) - r) / .02, 0, 1)) # folds in the middle too
                s = np.clip((OUTER - r) / (OUTER - INNER), 0, 1) * near * facing
                s = s * s * (3 - 2 * s)
                if FULL: # no sudden change between neighbours, which would pinch the cloth
                    e = np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])
                    e = np.unique(np.vstack([e, e[:, ::-1]]), axis=0)
                    many = np.maximum(np.bincount(e[:, 0], minlength=len(s)), 1)
                    for _ in range(12):
                        s = .5 * s + .5 * np.bincount(e[:, 0], s[e[:, 1]], len(s)) / many
                    s *= near
                s = s * hold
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
            clothes.append((q, X, nn))
            hit = w[inv] > 0
            allP[used[hit]] = X[inv][hit]
            allN[used[hit]] = nn[inv][hit]
            if uv is not None:
                allU[used[hit]] = uv[hit]
            print("%s: %s, %d points, up to %.1f mm" % (path.split('/')[-1], name, (w > 0).sum(), moved * 1000))
    if FULL and clothes:
        new, normal = (np.vstack([c[k] for c in clothes]) for k in (1, 2))
        for m in j['meshes']:
            for p in m['primitives']:
                name = j['materials'][p['material']]['name']
                P = view(p['attributes']['POSITION'])
                if name.startswith("Skin") and not layers:
                    tuck(P, new, normal, AT)
                elif any(w in name.lower() for w in ("pearl", "bead")): # they go with the cloth under them
                    F = view(p['indices']).ravel()
                    used, F = np.unique(F, return_inverse=True)
                    Q = P[used].copy()
                    settle(Q, F.reshape(-1, 3), new, normal)
                    P[used] = Q
    open(path, 'wb').write(b)

for path in sys.argv[1:]:
    if path != "full":
        run(path)

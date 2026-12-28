"""Cuts a player model from ara3d into the parts that the wardrobe combines.

    python3 split.py model.glb out.glb top|low|head|all [--tights]

top:  the garments above the waist, with the arms and trunk that show
low:  the garments below the waist, shoes and legs; also carries the skeleton's clips
head: head, eyes and hair, with the painted part of a haircut as the surface "Scalp"
all:  the whole person, only to give a passer-by in a skirt their tights
All parts of one body share a skeleton, so scripts/character.gd can hang them on each other. Needs numpy.
"""
import json, re, struct, sys
import numpy as np

# The cut through the trunk, in metres above the hips. Every top reaches below it and every bottom above it.
CUT = 0.26
BANDS = [(9, 0.03, ""), (0.03, -0.05, " band"), (-0.05, -0.16, " hem"), (-0.16, -9, " tail")] # from the cut, in metres
HEAD = re.compile(r"Mouth|Eye|Hair|hair|Buzz|Braids|Earpiece")
LOW = re.compile(r"Shoes|Boot|Sneaker|Loafer|Oxford|Horsebit|pants|jeans|Jeans|trousers|Trousers|skirt|Wrapper|Briefs|shorts|Shorts|Cargo|Belt|Heel")
MIXED = re.compile(r"^Skin|^Neon|^Straps|^Outfit")
TYPES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
KINDS = {5123: "<u2", 5125: "<u4", 5126: "<f4", 5121: "u1"}


def run(src, dst, part, tights):
    data = open(src, "rb").read()
    size = struct.unpack("<I", data[12:16])[0]
    g = json.loads(data[20:20 + size])
    blob = data[28 + size:]

    def read(i):
        a = g["accessors"][i]
        v = g["bufferViews"][a["bufferView"]]
        n = TYPES[a["type"]]
        assert "byteStride" not in v or v["byteStride"] == n * np.dtype(KINDS[a["componentType"]]).itemsize
        return np.frombuffer(blob, KINDS[a["componentType"]], a["count"] * n, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, n)

    skin = g["skins"][0]
    names = [g["nodes"][j]["name"] for j in skin["joints"]]
    waist = CUT - float(read(skin["inverseBindMatrices"])[names.index("Hips")][13])
    # 0 head, 1 arm, 2 leg, 3 trunk
    limb = np.array([0 if re.search("Head|Eye|Jaw|Tongue", n) else 1 if re.search("Shoulder|Arm|Hand|Weapon", n) else 2 if re.search("Leg|Foot|Toe", n) else 3 for n in names])
    out, views, accessors = bytearray(), [], []

    def store(raw, extra=None):
        while len(out) % 4:
            out.append(0)
        views.append({"buffer": 0, "byteOffset": len(out), "byteLength": len(raw), **(extra or {})})
        out.extend(raw)
        return len(views) - 1

    def add(like, values):
        a = {k: v for k, v in g["accessors"][like].items() if k not in ("bufferView", "byteOffset", "min", "max")}
        a["count"] = len(values)
        a["bufferView"] = store(values.tobytes())
        if a["type"] == "VEC3" or a["type"] == "SCALAR" and a["componentType"] == 5126:
            a["min"], a["max"] = values.min(0).tolist(), values.max(0).tolist()
        accessors.append(a)
        return len(accessors) - 1

    cropped = any(re.search("Buzz|Braids|Hair spikes", m["name"]) for m in g["materials"])
    prims = []
    for p in g["meshes"][0]["primitives"]:
        name = g["materials"][p["material"]]["name"]
        faces = read(p["indices"]).reshape(-1, 3)
        at = p["attributes"]
        if MIXED.search(name):
            where = limb[np.take_along_axis(read(at["JOINTS_0"]), read(at["WEIGHTS_0"]).argmax(1)[:, None], 1)[:, 0]][faces]
            head = (where == 0).all(1)
            up = (where == 1).any(1) | ((where != 2).all(1) & (read(at["POSITION"])[faces][:, :, 1].mean(1) > waist)) & ~head
            if name.startswith("Outfit"):
                up = read(at["POSITION"])[faces][:, :, 1].mean(1) > waist + 0.03
                head = np.zeros_like(up)
            if part == "all":
                parts = [(faces[up | head], False), (faces[~up & ~head], True)] if name == "Skin" else [(faces, False)]
            else:
                parts = [(faces[{"head": head, "top": up, "low": ~up & ~head}[part]], part == "low" and name == "Skin")]
                if name == "Skin details" and part == "head" and cropped: # stubble and partings are painted there, beside the lips
                    uv = read(at["TEXCOORD_0"])[parts[0][0]]
                    scalp = ((uv[:, :, 1] > 0.1) & (uv[:, :, 1] < 0.9) & (uv[:, :, 0] < 0.89)).all(1)
                    parts = [(parts[0][0][~scalp], False), (parts[0][0][scalp], "Scalp")]
        elif part != "all" and part != ("head" if HEAD.search(name) else "low" if LOW.search(name) else "top"):
            continue
        elif part == "top":
            # what hangs below the waist becomes surfaces of its own, so that it can be tucked into a skirt
            where = limb[np.take_along_axis(read(at["JOINTS_0"]), read(at["WEIGHTS_0"]).argmax(1)[:, None], 1)[:, 0]][faces]
            height = np.where((where != 1).all(1), read(at["POSITION"])[faces][:, :, 1].mean(1) - waist, 1.0)
            parts = [(faces[(height < above) & (height >= below)], end) for above, below, end in BANDS]
        else:
            parts = [(faces, False)]
        if tights and (name == "Briefs" or part == "low" and name == "Skin details"):
            continue
        for faces, legs in parts:
            if len(faces) == 0:
                continue
            used, index = np.unique(faces, return_inverse=True)
            q = {"attributes": {k: add(i, read(i)[used]) for k, i in at.items()}, "material": p["material"], "mode": 4}
            q["indices"] = add(p["indices"], index.reshape(-1, 1).astype(KINDS[g["accessors"][p["indices"]]["componentType"]]))
            if legs and tights:
                q["material"] = len(g["materials"])
            elif legs == "Scalp": # a surface of its own, so that it can take the colour of the hair
                g["materials"].append({**json.loads(json.dumps(g["materials"][p["material"]])), "name": legs})
                q["material"] = len(g["materials"]) - 1
            elif legs and part == "top":
                g["materials"].append({**json.loads(json.dumps(g["materials"][p["material"]])), "name": name + legs})
                q["material"] = len(g["materials"]) - 1
            prims.append(q)
    if tights:
        g["materials"].append({"name": "Tights", "pbrMetallicRoughness": {"baseColorFactor": [0.012, 0.011, 0.016, 1], "metallicFactor": 0, "roughnessFactor": 0.75}})

    # keep only the materials and pictures that are left
    mats = sorted({q["material"] for q in prims})
    for q in prims:
        q["material"] = mats.index(q["material"])
    g["materials"] = [g["materials"][m] for m in mats]
    textures, images = [], []

    def walk(o):
        if isinstance(o, dict):
            for k, v in o.items():
                if k.endswith("Texture") and "index" in v:
                    t = dict(g["textures"][v["index"]])
                    if t["source"] not in images:
                        images.append(t["source"])
                    t["source"] = images.index(t["source"])
                    textures.append(t)
                    v["index"] = len(textures) - 1
                else:
                    walk(v)
        elif isinstance(o, list):
            for v in o:
                walk(v)

    walk(g["materials"])
    pictures = []
    for i in images:
        v = g["bufferViews"][g["images"][i]["bufferView"]]
        o = v.get("byteOffset", 0)
        pictures.append({**g["images"][i], "bufferView": store(blob[o:o + v["byteLength"]])})
    skin["inverseBindMatrices"] = add(skin["inverseBindMatrices"], read(skin["inverseBindMatrices"]))
    if part in ("low", "all"):
        seen = {}
        for a in g["animations"]:
            for s in a["samplers"]:
                for k in ("input", "output"):
                    if s[k] not in seen:
                        seen[s[k]] = add(s[k], read(s[k]))
                    s[k] = seen[s[k]]
    else:
        g.pop("animations", None)
    g["meshes"] = [{**g["meshes"][0], "primitives": prims}]
    g["images"], g["textures"] = pictures, textures
    if not pictures:
        del g["images"], g["textures"]
    g["accessors"], g["bufferViews"] = accessors, views
    while len(out) % 4:
        out.append(0)
    g["buffers"] = [{"byteLength": len(out)}]
    head = json.dumps(g, separators=(",", ":")).encode()
    head += b" " * (-len(head) % 4)
    with open(dst, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(head) + len(out)) + struct.pack("<I4s", len(head), b"JSON") + head + struct.pack("<I4s", len(out), b"BIN\0") + out)


run(sys.argv[1], sys.argv[2], sys.argv[3], "--tights" in sys.argv)

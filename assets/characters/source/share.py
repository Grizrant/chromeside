"""Moves the pictures inside models to textures/, one file per picture however many models use it.

    python3 source/share.py *.glb player/*.glb      (from assets/characters)

Run it on every model that is added or exported again. The .import file written beside each picture turns mipmaps on and
keeps the picture compressed in graphics memory, where it would take four to eight times as much otherwise.
"""
import hashlib, json, os, re, struct, sys

HOME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEXTURES = os.path.join(HOME, "textures")
IMPORT = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\ncompress/normal_map=%d\nmipmaps/generate=true\nroughness/mode=0\ndetect_3d/compress_to=1\n'


def run(path):
    data = open(path, "rb").read()
    size = struct.unpack("<I", data[12:16])[0]
    g = json.loads(data[20:20 + size])
    blob = data[28 + size:]
    gone = set()
    for image in g.get("images", []):
        if "bufferView" not in image:
            continue
        v = g["bufferViews"][image["bufferView"]]
        start = v.get("byteOffset", 0)
        picture = blob[start:start + v["byteLength"]]
        stem, end = os.path.splitext(image.get("name", "picture"))
        end = {"image/png": ".png", "image/jpeg": ".jpg"}[image["mimeType"]]
        name = "%s_%s%s" % (re.sub(r"\W+", "_", stem), hashlib.md5(picture).hexdigest()[:8], end)
        known = [f for f in os.listdir(TEXTURES) if f.endswith(name[-12:])]
        if known:
            name = known[0]
        else:
            open(os.path.join(TEXTURES, name), "wb").write(picture)
            open(os.path.join(TEXTURES, name + ".import"), "w").write(IMPORT % (1 if "_normal_" in name else 0))
        gone.add(image.pop("bufferView"))
        image.pop("mimeType")
        image["uri"] = os.path.relpath(os.path.join(TEXTURES, name), os.path.dirname(os.path.abspath(path)))
    if not gone:
        return
    out, views, moved = bytearray(), [], {}
    for i, v in enumerate(g["bufferViews"]):
        if i in gone:
            continue
        out.extend(b"\0" * (-len(out) % 4))
        start = v.get("byteOffset", 0)
        moved[i] = len(views)
        views.append({**v, "byteOffset": len(out)})
        out.extend(blob[start:start + v["byteLength"]])
    for a in g["accessors"]:
        if "bufferView" in a:
            a["bufferView"] = moved[a["bufferView"]]
        assert "sparse" not in a
    out.extend(b"\0" * (-len(out) % 4))
    g["bufferViews"], g["buffers"] = views, [{"byteLength": len(out)}]
    head = json.dumps(g, separators=(",", ":")).encode()
    head += b" " * (-len(head) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(head) + len(out)) + struct.pack("<I4s", len(head), b"JSON") + head + struct.pack("<I4s", len(out), b"BIN\0") + out)


os.makedirs(TEXTURES, exist_ok=True)
for path in sys.argv[1:]:
    run(path)

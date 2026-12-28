"""Writes the settings for every hairstyle of the player, to export with ara3d and cut with split.py.

    python3 source/hair.py out/      (from assets/characters)

Everything is made in white (hairTint a shade off, because pure white means undyed); scripts/character.gd gives it the
colour that the player chose. Each style becomes player/<body>_head_<name>.glb, with the names of HAIRS in scripts/state.gd.
"""
import json, os, sys

HOME = os.path.dirname(os.path.abspath(__file__))
STYLES = {
    "shaved": "skin_cut", "buzz": "buzz", "rows": "cornrows", "mohawk": "mohawk", "short": "short04", "quiff": "short01", "swept": "culturalibre_hair_05",
    "slick": "culturalibre_hair_02", "curls": "afro01", "bob": "bob02", "slant": "bob01", "fringe": "toigo_blunt_bob_with_bangs", "lob": "toigo_curled_under_bob",
    "box": "box_braids", "long": "culturalibre_hair_01", "pony": "ponytail01", "bun": "rehmanpolanski_hair_bun_brown", "braid": "braid01",
    "twin": "elvs_double_mh_braid", "crown": "elvs_reverse_french_braid_bun",
}

for body in ("female", "male"):
    for name, style in STYLES.items():
        s = json.load(open(os.path.join(HOME, "player", body + "_top_blouse.json")))
        s["params"].update(hair=style, hairTint="#fefefe", hairColor="#ffffff", name="%s_head_%s" % (body, name))
        json.dump(s, open(os.path.join(sys.argv[1], "%s_head_%s.json" % (body, name)), "w"))

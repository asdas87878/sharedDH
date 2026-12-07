"""Mock-ups of the four Robux packs in four new styles (NULLROOM p4, 2026-12-07; docs/design/packs-restyle.md): for each
style the four store icons (512 px), the Shop's big card of each pack, the pack popup and the round corner icon, then a
sheet a style and one overview. Drawn as HTML pages through headless Chromium with Roblox's own built-in fonts (so every
style can be built in game), the Shop's own O2 and cash icons and the fish rendered in Blender by render_heroes.py.
Nothing here is game code; nothing is uploaded or generated; tools/robux/icons (the live icons) is not touched.

    blender -b --python tools/ui/packs_restyle/render_heroes.py -- <work>/renders 1024   (once; heavy on a small PC)
    python3 tools/ui/packs_restyle/build.py <work> <out folder>

<work>/renders holds <Fish>.png (outlined) from render_heroes.py; the pages and shots go to <work>/pages.
"""
import glob
import math
import os
import random
import shutil
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
WORK, OUT = Path(sys.argv[1]), Path(sys.argv[2])
REN, PAGES = WORK / "renders", WORK / "pages"
PAGES.mkdir(parents=True, exist_ok=True)
OUT.mkdir(parents=True, exist_ok=True)
FONTS = Path(sorted(glob.glob(os.path.expanduser(
    "~/.var/app/org.vinegarhq.Vinegar/data/vinegar/versions/*/content/fonts/FredokaOne-Regular.ttf")))[-1]).parent
ROBUX = FONTS.parent / "textures/ui/common/robux@3x.png"
O2, CASH = ROOT / "art/ui/icons/oxygen.png", ROOT / "art/ui/icons/cash.png"
CHROME = shutil.which("chromium") or shutil.which("google-chrome")

# The rarity palettes of the Index's tags (src/client/UI/Tags.luau: Light, Mid, Dark, Deep)
RARITY = {
    "Epic": ("#f4d2ff", "#ba62ff", "#762ed8", "#3a1278"),
    "Legendary": ("#fffcc8", "#ffd030", "#ee8010", "#7a3406"),
    "Mythic": ("#ffd2b4", "#ff4862", "#c0166a", "#5c0838"),
    "Secret": ("#ffffff", "#c88cff", "#6e3cc8", "#1a0e2e"),
}
RAINBOW = "#ff4b4b, #ffb21e, #fff23a, #4ee06a, #3ac8ff, #7a5cff, #ff5ce1, #ff4b4b"

# The four packs as on sale (src/shared/Products.luau, 2026-12-07). Earn: the hero's tank earning, Colossal plain, as
# docs/design/update-2-monetisation.md gives it (the live card works it out from Config). Badge: the icon's one big
# value badge; every one is true (docs/design/packs-restyle.md, "Value framing").
PACKS = {
    "Starter": dict(name="Great White Pack", hero="Great White", fish="GreatWhite", rarity="Epic", price=49,
                    oxy="+50K", cash="+$1M", earn="+$742/s", boost="1 hour", bonus=[], badge=("2X", "VALUE"),
                    tag="2X VALUE", corner="STARTER PACK!"),
    "Xiphactinus": dict(name="Xiphactinus Pack", hero="Xiphactinus", fish="Xiphactinus", rarity="Legendary", price=79,
                        oxy="+250K", cash="+$5M", earn="+$18K/s", boost="75 min", bonus=[], badge=("+250K", "O₂"),
                        tag="LEGENDARY FISH", corner="XIPHACTINUS!"),
    "Kraken": dict(name="Kraken Pack", hero="Kraken", fish="Kraken", rarity="Mythic", price=149, oxy="+1M",
                   cash="+$25M", earn="+$3.3M/s", boost="90 min", bonus=[("Otodus", "Otodus")], badge=("2", "FISH!"),
                   tag="2 FISH", corner="KRAKEN!"),
    "Devourer": dict(name="Devourer Pack", hero="The Devourer", fish="TheDevourer", rarity="Secret", price=299,
                     oxy="+4M", cash="+$100M", earn="+$4.39B/s", boost="2 hours",
                     bonus=[("MoltenMegalodon", "Molten Megalodon"), ("BoneLeviathan", "Bone Leviathan")],
                     badge=("3", "FISH!"), tag="3 FISH", corner="DEVOURER!"),
}
STYLES = {
    "A": ("GLOSSY PREMIUM", "a gold-rimmed glossy tile in the fish's rarity colours, the fish breaking out of it"),
    "B": ("NEON DEEP-SEA", "the abyss at night: neon rims and a glowing fish in its rarity colour"),
    "C": ("TREASURE CHEST", "the fish bursting out of an open chest, every reward spilling out in sight"),
    "D": ("COMIC BURST", "halftone, a starburst, ink outlines and a stamped badge"),
}


def url(p: Path) -> str:
    return "file://" + str(p).replace(" ", "%20")


def head(w: int, h: int, extra: str = "") -> str:
    faces = "".join(f'@font-face{{font-family:"{n}";src:url("{url(FONTS / f)}")}}' for n, f in [
        ("Fredoka", "FredokaOne-Regular.ttf"), ("Luckiest", "LuckiestGuy-Regular.ttf"),
        ("Bangers", "Bangers-Regular.ttf"), ("Sarpanch", "Sarpanch-Bold.ttf")])
    return f"""<!doctype html><html><head><meta charset="utf-8"><style>{faces}
*{{box-sizing:border-box;margin:0;padding:0}}
html,body{{width:{w}px;height:{h}px;overflow:hidden;background:transparent}}
.abs{{position:absolute}}
.ink{{paint-order:stroke fill;-webkit-text-stroke:var(--sw,8px) var(--sc,#1a1230)}}
{extra}</style></head><body>"""


def vars_for(p: dict) -> str:
    lt, md, dk, dp = RARITY[p["rarity"]]
    return f"--l:{lt};--m:{md};--d:{dk};--deep:{dp};"


def star(n: int, r1: float, r2: float, cx: float, cy: float, jitter: float = 0, seed: int = 1) -> str:
    rnd = random.Random(seed)
    pts = []
    for i in range(n * 2):
        a = math.pi * i / n - math.pi / 2
        r = (r1 if i % 2 == 0 else r2) * (1 + rnd.uniform(-jitter, jitter))
        pts.append(f"{cx + r * math.cos(a):.1f},{cy + r * math.sin(a):.1f}")
    return " ".join(pts)


# Where each hero sits in a 512 px icon: (left, top, width), so no fin or arm leaves the tile
FIT = {"GreatWhite": (40, 90, 430), "Xiphactinus": (20, 130, 470), "Kraken": (50, 74, 400), "TheDevourer": (34, 96, 440)}


def placed(p: dict, dx: int = 0, dy: int = 0, k: float = 1.0) -> str:
    x, y, w = FIT[p["fish"]]
    return f"left:{x + dx + w * (1 - k) / 2:.0f}px;top:{y + dy:.0f}px;width:{w * k:.0f}px"


def fish(p: dict, cls: str, style: str) -> str:
    return f'<img class="abs {cls}" style="{style}" src="{url(REN / (p["fish"] + ".png"))}">'


def rarity_fill(p: dict, solid: str) -> str:
    return f"linear-gradient(90deg,{RAINBOW})" if p["rarity"] == "Secret" else solid


def bubbles(seed: int, n: int, w: int, h: int, colour: str, glow: bool) -> str:
    rnd = random.Random(seed)
    out = []
    for _ in range(n):
        s = rnd.uniform(4, 14)
        x, y = rnd.uniform(0, w), rnd.uniform(0, h)
        sh = f"box-shadow:0 0 {s*1.5:.0f}px {colour};" if glow else ""
        out.append(f'<div class="abs" style="left:{x:.0f}px;top:{y:.0f}px;width:{s:.0f}px;height:{s:.0f}px;'
                   f'border-radius:50%;background:{colour};opacity:{rnd.uniform(.35, .9):.2f};{sh}"></div>')
    return "".join(out)


# ---------------------------------------------------------------------------------------------------------------- icons
def chest_svg(p: dict, w: int) -> str:
    """a chunky open chest in the game's blocky look; its lock's gem in the rarity colour"""
    md = RARITY[p["rarity"]][1]
    return f"""<svg width="{w}" height="{w*0.62:.0f}" viewBox="0 0 400 248" style="overflow:visible">
<defs><linearGradient id="wd" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#b5682e"/><stop offset="1" stop-color="#6e3512"/></linearGradient>
<linearGradient id="gd" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff2a0"/><stop offset=".5" stop-color="#ffc21c"/><stop offset="1" stop-color="#d98600"/></linearGradient>
<radialGradient id="glw"><stop offset="0" stop-color="#fff8c0" stop-opacity="1"/><stop offset="1" stop-color="#ffcc33" stop-opacity="0"/></radialGradient></defs>
<g stroke="#2a140a" stroke-width="10" stroke-linejoin="round">
<polygon points="40,96 360,96 386,8 14,8" fill="url(#wd)" transform="translate(0,-14)"/>
<rect x="14" y="-6" width="372" height="22" fill="url(#gd)"/>
<ellipse cx="200" cy="96" rx="168" ry="30" fill="#3a1a08"/>
<ellipse cx="200" cy="90" rx="190" ry="70" fill="url(#glw)" stroke="none" opacity=".9"/>
<rect x="24" y="96" width="352" height="146" rx="10" fill="url(#wd)"/>
<line x1="24" y1="150" x2="376" y2="150" stroke-width="6" opacity=".45"/>
<line x1="24" y1="196" x2="376" y2="196" stroke-width="6" opacity=".45"/>
<rect x="24" y="96" width="352" height="26" fill="url(#gd)"/>
<rect x="56" y="96" width="34" height="146" fill="url(#gd)"/><rect x="310" y="96" width="34" height="146" fill="url(#gd)"/>
<rect x="162" y="112" width="76" height="86" rx="10" fill="url(#gd)"/>
<polygon points="200,128 222,152 200,178 178,152" fill="{md}" stroke-width="6"/>
<polygon points="200,134 210,148 200,150 190,146" fill="#fff" stroke="none" opacity=".7"/></g></svg>"""


def icon_html(sk: str, key: str) -> str:
    p = PACKS[key]
    v = vars_for(p)
    lt, md, dk, dp = RARITY[p["rarity"]]
    big, small = p["badge"]
    word = p["hero"].upper().replace("THE ", "")
    v += f"--nf:{44 if len(word) <= 8 else 32}px;--bf:{64 if len(big) <= 3 else 46}px;"
    if sk == "A":
        rim = f"linear-gradient(135deg,{RAINBOW})" if p["rarity"] == "Secret" else \
            "linear-gradient(160deg,#fff6b0 0%,#ffc81e 30%,#c97a00 60%,#ffe680 80%,#b06a00 100%)"
        css = f"""
.rim{{left:10px;top:10px;width:492px;height:492px;border-radius:70px;background:{rim};box-shadow:0 8px 0 #2a1650}}
.tile{{left:28px;top:28px;width:456px;height:456px;border-radius:54px;overflow:hidden;
 background:radial-gradient(circle at 50% 42%,var(--l) 0%,var(--m) 30%,var(--d) 68%,var(--deep) 100%);
 box-shadow:inset 0 0 0 5px rgba(0,0,0,.35)}}
.rays{{inset:0;background:repeating-conic-gradient(from 0deg at 50% 42%,rgba(255,255,255,.2) 0 9deg,transparent 9deg 18deg);
 -webkit-mask:radial-gradient(circle at 50% 42%,#000 10%,transparent 72%)}}
.sheen{{left:-40px;top:-170px;width:540px;height:330px;border-radius:50%;
 background:linear-gradient(180deg,rgba(255,255,255,.55),rgba(255,255,255,0));}}
.hero{{filter:drop-shadow(4px 0 0 #fff) drop-shadow(-4px 0 0 #fff) drop-shadow(0 4px 0 #fff) drop-shadow(0 -4px 0 #fff) drop-shadow(0 0 18px rgba(255,255,255,.6)) drop-shadow(0 10px 0 rgba(20,10,40,.35))}}
.rib{{left:50%;top:6px;transform:translateX(-50%);padding:6px 26px 4px;border-radius:22px;background:{rarity_fill(p, dk)};
 border:5px solid #1a1230;font:30px Fredoka;color:#fff;--sw:7px;letter-spacing:1px;white-space:nowrap}}
.badge{{right:-2px;bottom:-2px;width:200px;height:200px}}
.btxt{{right:0;bottom:22px;width:200px;text-align:center;font:var(--bf)/0.9 Fredoka;color:#fff;--sw:10px;transform:rotate(-8deg)}}
.btxt small{{display:block;font-size:34px;color:#fff36a}}
.name{{left:0;right:0;bottom:30px;text-align:center;font:var(--nf) Fredoka;color:#fff;--sw:10px;padding-right:170px}}"""
        burst = (f'<svg class="abs badge" viewBox="0 0 200 200"><polygon points="{star(16, 98, 78, 100, 100)}" '
                 f'fill="#ff3d55" stroke="#1a1230" stroke-width="8" stroke-linejoin="round"/>'
                 f'<circle cx="100" cy="100" r="62" fill="#ff6a7c" opacity=".45"/></svg>')
        body = (f'<div class="abs rim"></div><div class="abs tile"><div class="abs rays"></div><div class="abs sheen"></div>'
                f'</div>{fish(p, "hero", placed(p, 0, -10, 1.06))}'
                f'<div class="abs rib ink">COLOSSAL {p["rarity"].upper()}</div>{burst}'
                f'<div class="abs btxt ink">{big}<small class="ink">{small}</small></div>'
                '')
    elif sk == "B":
        edge = f"conic-gradient({RAINBOW})" if p["rarity"] == "Secret" else md
        css = f"""
.bg{{left:8px;top:8px;width:496px;height:496px;border-radius:60px;overflow:hidden;
 background:radial-gradient(circle at 50% 46%,{dk} 0%,#0b1a3a 52%,#030714 100%)}}
.shaft{{top:-40px;width:90px;height:600px;background:linear-gradient(180deg,rgba(140,220,255,.22),transparent 70%);transform:rotate(18deg)}}
.edge{{left:8px;top:8px;width:496px;height:496px;border-radius:60px;padding:7px;background:{edge};
 -webkit-mask:linear-gradient(#000 0 0) content-box,linear-gradient(#000 0 0);-webkit-mask-composite:xor;
 filter:drop-shadow(0 0 10px {md}) drop-shadow(0 0 22px {md})}}
.hero{{filter:drop-shadow(0 0 6px {lt}) drop-shadow(0 0 26px {md}) drop-shadow(0 0 50px {md})}}
.rib{{left:0;right:0;top:28px;text-align:center;font:30px Sarpanch;letter-spacing:6px;color:{lt};
 text-shadow:0 0 8px {md},0 0 18px {md},0 0 30px {md}}}
.pill{{right:26px;bottom:26px;padding:10px 22px 8px;border-radius:26px;background:rgba(3,7,20,.85);border:4px solid {lt};
 box-shadow:0 0 14px {md},0 0 30px {md},inset 0 0 14px {md};text-align:center;font:calc(var(--bf) * .9)/0.9 Fredoka;color:#fff;
 text-shadow:0 0 10px {lt},0 0 24px {md}}}
.pill small{{display:block;font-size:26px;letter-spacing:4px;color:{lt}}}
.name{{left:34px;bottom:34px;font:var(--nf,40px)/1 Fredoka;color:#fff;letter-spacing:2px;text-shadow:0 0 10px {md},0 0 22px {md}}}"""
        body = (f'<div class="abs bg"><div class="abs shaft" style="left:80px"></div><div class="abs shaft" style="left:260px;width:50px">'
                f'</div>{bubbles(list(PACKS).index(key) + 11, 34, 496, 496, lt, True)}</div><div class="abs edge"></div>'
                f'{fish(p, "hero", placed(p, 0, 10, 1.0))}<div class="abs rib">{p["rarity"].upper()}</div>'
                f'<div class="abs pill">{big}<small>{small}</small></div>')
    elif sk == "C":
        css = f"""
.bg{{left:8px;top:8px;width:496px;height:496px;border-radius:60px;overflow:hidden;border:8px solid #2a140a;
 background:radial-gradient(circle at 50% 78%,#fff2a8 0%,#ffbf3a 22%,{md} 52%,{dp} 100%)}}
.rays{{inset:0;background:repeating-conic-gradient(from 0deg at 50% 78%,rgba(255,240,170,.3) 0 7deg,transparent 7deg 16deg)}}
.chest{{left:66px;bottom:16px}}
.hero{{filter:drop-shadow(4px 0 0 #fff6c8) drop-shadow(-4px 0 0 #fff6c8) drop-shadow(0 4px 0 #fff6c8) drop-shadow(0 -4px 0 #fff6c8) drop-shadow(0 0 20px #fff2a8) drop-shadow(0 8px 0 rgba(42,20,10,.4))}}
.coin{{width:46px;height:46px;border-radius:50%;background:radial-gradient(circle at 35% 30%,#fff6b0,#ffc21c 55%,#c97a00);
 border:5px solid #2a140a;font:24px/36px Luckiest;color:#a35a00;text-align:center}}
.prop{{filter:drop-shadow(0 4px 0 rgba(42,20,10,.35))}}
.rib{{left:50%;top:22px;transform:translateX(-50%) rotate(-3deg);padding:8px 26px 2px;background:#f6e2b0;border:5px solid #2a140a;
 border-radius:8px;font:30px Luckiest;color:{dk if p["rarity"] != "Secret" else "#6e3cc8"};white-space:nowrap;box-shadow:0 5px 0 #2a140a}}
.badge{{right:14px;top:84px;width:150px;height:150px;border-radius:50%;
 background:radial-gradient(circle at 35% 30%,#fff6b0,#ffc21c 55%,#c97a00);border:7px solid #2a140a;box-shadow:0 6px 0 #2a140a;
 text-align:center;padding-top:26px;font:calc(var(--bf) * .8)/0.9 Luckiest;color:#fff;--sw:8px;--sc:#5a2a00;transform:rotate(10deg)}}
.badge small{{display:block;font-size:28px;color:#fff;margin-top:4px}}"""
        props = (f'<img class="abs prop" src="{url(O2)}" style="left:30px;top:250px;width:84px;transform:rotate(-12deg)">'
                 f'<img class="abs prop" src="{url(O2)}" style="left:96px;top:196px;width:52px">'
                 f'<img class="abs prop" src="{url(CASH)}" style="right:30px;top:272px;width:96px;transform:rotate(14deg)">'
                 f'<div class="abs coin" style="left:44px;top:372px">$</div><div class="abs coin" style="right:44px;top:380px;transform:rotate(20deg)">$</div>'
                 f'<div class="abs coin" style="left:150px;top:150px;width:36px;height:36px;font-size:18px;line-height:26px">$</div>')
        body = (f'<div class="abs bg"><div class="abs rays"></div></div><div class="abs chest">{chest_svg(p, 380)}</div>'
                f'{props}{fish(p, "hero", placed(p, 0, -6, 0.92))}'
                f'<div class="abs rib">COLOSSAL {p["rarity"].upper()}</div>'
                f'<div class="abs badge ink">{big}<small class="ink">{small}</small></div>')
    else:
        css = f"""
.bg{{left:8px;top:8px;width:496px;height:496px;border-radius:30px;overflow:hidden;border:10px solid #111;
 background:radial-gradient(circle,{dk} 28%,transparent 31%) 0 0/22px 22px,{md}}}
.lines{{inset:0;background:repeating-conic-gradient(from 0deg at 50% 50%,rgba(255,255,255,.28) 0 4deg,transparent 4deg 13deg)}}
.burst{{left:0;top:0;width:512px;height:512px}}
.hero{{filter:drop-shadow(4px 0 0 #fff) drop-shadow(-4px 0 0 #fff) drop-shadow(0 4px 0 #fff) drop-shadow(0 -4px 0 #fff) drop-shadow(7px 9px 0 #111)}}
.cap{{left:22px;top:24px;padding:6px 16px 2px;background:#fff23a;border:5px solid #111;font:40px Bangers;letter-spacing:2px;color:#111;
 transform:rotate(-5deg);box-shadow:6px 6px 0 #111}}
.badge{{right:-6px;bottom:-4px;width:230px;height:230px}}
.btxt{{right:6px;bottom:52px;width:210px;text-align:center;font:calc(var(--bf) * 1.2)/0.82 Bangers;color:#fff;--sw:10px;--sc:#111;transform:rotate(-12deg);
 letter-spacing:2px}}
.btxt small{{display:block;font-size:44px;color:#fff23a}}
.name{{left:26px;bottom:26px;font:calc(var(--nf) * 1.3)/1 Bangers;letter-spacing:2px;color:#fff;--sw:10px;--sc:#111;text-shadow:5px 5px 0 #111}}"""
        body = (f'<div class="abs bg"><div class="abs lines"></div></div>'
                f'<svg class="abs burst" viewBox="0 0 512 512"><polygon points="{star(14, 230, 150, 256, 236, .16, 3)}" fill="#fff6a0" '
                f'stroke="#111" stroke-width="9" stroke-linejoin="round"/></svg>{fish(p, "hero", placed(p, 0, 0, 1.04))}'
                f'<div class="abs cap">{p["rarity"].upper()}!</div>'
                f'<svg class="abs badge" viewBox="0 0 230 230"><polygon points="{star(12, 112, 70, 115, 115, .18, 7)}" fill="#ff2e3f" '
                f'stroke="#111" stroke-width="9" stroke-linejoin="round"/></svg>'
                f'<div class="abs btxt ink">{big}<small class="ink">{small}</small></div>')
    return head(512, 512, css) + f'<div class="abs" style="{v}inset:0">{body}</div></body></html>'


# ----------------------------------------------------------------------------------------------------- the big card
CARD_W, CARD_H = 1120, 540
THEMES = {
    # card background, panel of the hero, row style, foot, title font, button
    "A": dict(font="Fredoka", ink="#1a1230"),
    "B": dict(font="Fredoka", ink="#030714"),
    "C": dict(font="Luckiest", ink="#2a140a"),
    "D": dict(font="Bangers", ink="#111"),
}


def card_css(sk: str, p: dict) -> str:
    lt, md, dk, dp = RARITY[p["rarity"]]
    t = THEMES[sk]
    base = f"""
.card{{left:0;top:0;width:{CARD_W}px;height:{CARD_H}px;overflow:hidden;font-family:{t['font']};color:#fff;--sc:{t['ink']}}}
.heroArea{{left:18px;top:18px;width:640px;height:400px;overflow:hidden}}
.title{{left:40px;top:28px;font-size:52px;--sw:10px;white-space:nowrap}}
.rar{{left:44px;top:96px;padding:4px 16px 2px;font-size:24px;border-radius:12px;white-space:nowrap}}
.hero{{}}
.chips{{left:40px;top:350px;display:flex;gap:10px}}
.chip{{height:56px;display:flex;align-items:center;gap:6px;padding:0 14px 0 6px;font-size:20px;white-space:nowrap}}
.chip img{{height:44px}}
.rows{{left:676px;top:18px;width:426px;height:400px;display:flex;flex-direction:column;gap:12px}}
.row{{flex:1;position:relative;display:flex;align-items:center;gap:14px;padding:0 16px;overflow:hidden}}
.row .ic{{width:92px;height:92px;object-fit:contain;flex:none}}
.row .big{{font-size:50px;line-height:1;--sw:9px}}
.row.f .big{{font-size:38px}}
.row .lab{{font-size:24px;line-height:1.05;--sw:6px}}
.row .earn{{font-size:28px;color:#7dff6a;--sw:6px}}
.foot{{left:18px;top:430px;width:1084px;height:92px;display:flex;align-items:center;padding:0 16px;gap:12px}}
.boostT{{font-size:28px;--sw:6px;white-space:nowrap}}
.bchip{{padding:6px 14px 4px;font-size:24px;white-space:nowrap;--sw:5px}}
.buy{{position:absolute;right:16px;top:8px;width:300px;height:62px;display:flex;align-items:center;justify-content:center;gap:10px;
 font-size:44px;--sw:8px}}
.buy img{{height:42px}}
.once{{position:absolute;right:16px;top:70px;width:300px;text-align:center;font-size:18px;--sw:4px}}
.tag{{left:500px;top:-4px;padding:8px 18px 4px;font-size:26px;--sw:6px;white-space:nowrap}}
"""
    rf = rarity_fill(p, dk)
    if sk == "A":
        rim = f"linear-gradient(135deg,{RAINBOW})" if p["rarity"] == "Secret" else \
            "linear-gradient(160deg,#fff6b0,#ffc81e 30%,#c97a00 60%,#ffe680 80%,#b06a00)"
        return base + f"""
.card{{border-radius:34px;background:{rim};padding:0}}
.inner{{left:8px;top:8px;right:8px;bottom:8px;border-radius:28px;background:linear-gradient(180deg,#2c2050,#171030)}}
.heroArea{{border-radius:24px;background:radial-gradient(circle at 45% 52%,{lt} 0%,{md} 32%,{dk} 70%,{dp} 100%);box-shadow:inset 0 0 0 4px rgba(0,0,0,.3)}}
.heroArea .rays{{inset:0;background:repeating-conic-gradient(from 0deg at 45% 55%,rgba(255,255,255,.2) 0 9deg,transparent 9deg 18deg);
 -webkit-mask:radial-gradient(circle at 45% 55%,#000 10%,transparent 70%)}}
.heroArea .sheen{{left:-60px;top:-230px;width:780px;height:390px;border-radius:50%;background:linear-gradient(180deg,rgba(255,255,255,.45),transparent)}}
.hero{{filter:drop-shadow(4px 0 0 #fff) drop-shadow(-4px 0 0 #fff) drop-shadow(0 4px 0 #fff) drop-shadow(0 -4px 0 #fff) drop-shadow(0 0 18px rgba(255,255,255,.6)) drop-shadow(0 10px 0 rgba(20,10,40,.35))}}
.rar{{background:{rf};border:4px solid #1a1230;--sw:5px}}
.chip{{background:rgba(26,18,48,.85);border:3px solid #ffd54a;border-radius:16px}}
.row{{border-radius:20px;border:4px solid #1a1230;box-shadow:inset 0 -8px 0 rgba(0,0,0,.18),inset 0 6px 0 rgba(255,255,255,.25)}}
.row.f{{background:linear-gradient(180deg,{md},{dk})}} .row.o{{background:linear-gradient(180deg,#5fd0ff,#1f7fe0)}}
.row.c{{background:linear-gradient(180deg,#7be05a,#2f9e2a)}}
.foot{{border-radius:20px;background:linear-gradient(180deg,#24305e,#141c3c)}}
.boostT{{color:#ffd54a}}
.bchip.o{{background:#1f7fe0;border-radius:10px}} .bchip.c{{background:#2f9e2a;border-radius:10px}}
.buy{{border-radius:18px;background:linear-gradient(180deg,#fff27a,#ffb000);border:4px solid #1a1230;box-shadow:0 6px 0 #1a1230,inset 0 -6px 0 rgba(0,0,0,.15)}}
.tag{{background:#ff3d55;border:4px solid #1a1230;border-radius:12px;transform:rotate(3deg);box-shadow:0 4px 0 #1a1230}}
"""
    if sk == "B":
        edge = f"linear-gradient(90deg,{RAINBOW})" if p["rarity"] == "Secret" else md
        return base + f"""
.card{{border-radius:30px;background:#030714}}
.inner{{inset:0;border-radius:30px;background:radial-gradient(circle at 28% 50%,{dk} 0%,#0b1a3a 46%,#030714 85%)}}
.edge{{inset:0;border-radius:30px;padding:5px;background:{edge};-webkit-mask:linear-gradient(#000 0 0) content-box,linear-gradient(#000 0 0);
 -webkit-mask-composite:xor;filter:drop-shadow(0 0 8px {md}) drop-shadow(0 0 18px {md})}}
.heroArea{{border-radius:22px}}
.hero{{filter:drop-shadow(0 0 6px {lt}) drop-shadow(0 0 26px {md}) drop-shadow(0 0 50px {md})}}
.title{{-webkit-text-stroke:0;letter-spacing:2px;text-shadow:0 0 10px {md},0 0 24px {md};font-size:48px}}
.rar{{font-family:Sarpanch;color:{lt};border:3px solid {lt};letter-spacing:4px;box-shadow:0 0 12px {md},inset 0 0 10px {md};text-shadow:0 0 8px {md};-webkit-text-stroke:0}}
.chip{{border:3px solid {lt};border-radius:14px;background:rgba(3,7,20,.8);box-shadow:0 0 10px {md};-webkit-text-stroke:0}}
.row{{border-radius:18px;background:rgba(3,7,20,.72);-webkit-text-stroke:0}}
.row *{{-webkit-text-stroke:0 !important}}
.row.f{{border:3px solid {lt};box-shadow:0 0 12px {md},inset 0 0 18px {md}}} .row.o{{border:3px solid #6fe3ff;box-shadow:0 0 12px #1fa8ff,inset 0 0 18px #1fa8ff}}
.row.c{{border:3px solid #8cff6a;box-shadow:0 0 12px #2fd02a,inset 0 0 18px #2fd02a}}
.row .big{{text-shadow:0 0 10px #fff8}} .row.o .big{{color:#bff4ff}} .row.c .big{{color:#d8ffcc}}
.row .ic{{filter:drop-shadow(0 0 10px #fff6)}}
.foot{{border-radius:18px;background:rgba(3,7,20,.75);border:2px solid #ffffff30}}
.foot *{{-webkit-text-stroke:0 !important}}
.boostT{{color:#ffe46a;text-shadow:0 0 10px #ffb000}}
.bchip.o{{border:2px solid #6fe3ff;border-radius:10px;color:#bff4ff;box-shadow:0 0 8px #1fa8ff}}
.bchip.c{{border:2px solid #8cff6a;border-radius:10px;color:#d8ffcc;box-shadow:0 0 8px #2fd02a}}
.buy{{border-radius:16px;background:linear-gradient(180deg,#38ffb4,#00b07a);color:#03140c;box-shadow:0 0 16px #38ffb4,0 0 34px #00b07a}}
.buy img{{filter:brightness(0)}}
.tag{{background:#030714;border:3px solid #ff5ce1;color:#ffd6f6;border-radius:12px;box-shadow:0 0 12px #ff5ce1;text-shadow:0 0 8px #ff5ce1;-webkit-text-stroke:0}}
"""
    if sk == "C":
        return base + f"""
.card{{border-radius:28px;background:#2a140a}}
.inner{{left:8px;top:8px;right:8px;bottom:8px;border-radius:22px;
 background:repeating-linear-gradient(0deg,#8a4a1e 0 46px,#7a3f17 46px 50px),#8a4a1e}}
.heroArea{{border-radius:18px;border:6px solid #2a140a;background:radial-gradient(circle at 50% 88%,#fff2a8 0%,#ffbf3a 22%,{md} 55%,{dp} 100%)}}
.heroArea .rays{{inset:0;background:repeating-conic-gradient(from 0deg at 50% 88%,rgba(255,240,170,.3) 0 7deg,transparent 7deg 16deg)}}
.hero{{filter:drop-shadow(4px 0 0 #fff6c8) drop-shadow(-4px 0 0 #fff6c8) drop-shadow(0 4px 0 #fff6c8) drop-shadow(0 -4px 0 #fff6c8) drop-shadow(0 0 20px #fff2a8) drop-shadow(0 8px 0 rgba(42,20,10,.4))}}
.title{{--sc:#2a140a;color:#fff6c8}}
.rar{{background:#f6e2b0;color:{dk if p["rarity"] != "Secret" else "#6e3cc8"};border:4px solid #2a140a;-webkit-text-stroke:0;transform:rotate(-2deg)}}
.chip{{background:#f6e2b0;color:#2a140a;border:4px solid #2a140a;border-radius:12px;-webkit-text-stroke:0}}
.row{{border-radius:16px;border:5px solid #2a140a;background:#f6e2b0;color:#2a140a;box-shadow:0 5px 0 #2a140a}}
.row *{{-webkit-text-stroke:0 !important}}
.row .lab{{color:#7a3f17}} .row.f .big{{color:{dk if p["rarity"] != "Secret" else "#6e3cc8"}}} .row.o .big{{color:#1f7fe0}} .row.c .big{{color:#2f8e2a}}
.row .earn{{color:#2f8e2a}}
.row::before{{content:"";position:absolute;left:0;top:0;bottom:0;width:14px;background:linear-gradient(180deg,#ffe680,#d98600);border-right:4px solid #2a140a}}
.foot{{border-radius:16px;background:#5a2c0e;border:5px solid #2a140a}}
.boostT{{color:#ffe680;--sc:#2a140a}}
.bchip{{border:3px solid #2a140a;border-radius:10px}} .bchip.o{{background:#1f7fe0}} .bchip.c{{background:#2f9e2a}}
.buy{{border-radius:16px;background:radial-gradient(circle at 40% 25%,#fff6b0,#ffc21c 55%,#c97a00);border:5px solid #2a140a;box-shadow:0 6px 0 #2a140a;--sc:#5a2a00}}
.tag{{background:#ff3d55;border:4px solid #2a140a;border-radius:10px;--sc:#2a140a;transform:rotate(3deg)}}
.buy img{{filter:brightness(.3)}}
"""
    return base + f"""
.card{{border-radius:18px;background:#111}}
.inner{{left:8px;top:8px;right:8px;bottom:8px;border-radius:12px;background:radial-gradient(circle,#ffffff24 25%,transparent 28%) 0 0/18px 18px,#1f2a44}}
.heroArea{{border-radius:12px;border:7px solid #111;background:radial-gradient(circle,{dk} 28%,transparent 31%) 0 0/20px 20px,{md}}}
.heroArea .rays{{inset:0;background:repeating-conic-gradient(from 0deg at 48% 56%,rgba(255,255,255,.3) 0 4deg,transparent 4deg 13deg)}}
.hero{{filter:drop-shadow(4px 0 0 #fff) drop-shadow(-4px 0 0 #fff) drop-shadow(0 4px 0 #fff) drop-shadow(0 -4px 0 #fff) drop-shadow(7px 9px 0 #111)}}
.title{{letter-spacing:2px;text-shadow:5px 5px 0 #111;font-size:60px;top:22px}}
.rar{{background:#fff23a;color:#111;border:4px solid #111;-webkit-text-stroke:0;transform:rotate(-4deg);box-shadow:4px 4px 0 #111;font-size:28px;top:98px;letter-spacing:2px}}
.chip{{background:#fff;color:#111;border:4px solid #111;border-radius:8px;box-shadow:4px 4px 0 #111;-webkit-text-stroke:0;font-size:24px}}
.row{{border-radius:10px;border:6px solid #111;box-shadow:6px 6px 0 #111;letter-spacing:1px}}
.row.f{{background:radial-gradient(circle,#ffffff38 25%,transparent 28%) 0 0/14px 14px,{md}}} .row.o{{background:radial-gradient(circle,#ffffff38 25%,transparent 28%) 0 0/14px 14px,#2a9bff}}
.row.c{{background:radial-gradient(circle,#ffffff38 25%,transparent 28%) 0 0/14px 14px,#3fc23a}}
.row .big{{font-size:58px;text-shadow:4px 4px 0 #111}} .row.f .big{{font-size:44px}} .row .lab{{font-size:28px}} .row .earn{{color:#fff23a;font-size:32px}}
.foot{{border-radius:10px;background:#fff23a;border:6px solid #111;color:#111}}
.foot .boostT{{color:#111;-webkit-text-stroke:0;font-size:34px;letter-spacing:1px}}
.bchip{{border:4px solid #111;border-radius:6px;font-size:28px;color:#fff;--sc:#111}} .bchip.o{{background:#2a9bff}} .bchip.c{{background:#3fc23a}}
.buy{{color:#fff;border-radius:10px;background:#ff2e3f;border:6px solid #111;box-shadow:6px 6px 0 #111;font-size:52px;letter-spacing:2px}}
.once{{color:#111;-webkit-text-stroke:0;font-size:20px;top:64px}}
.buy{{height:54px;top:4px}}
.tag{{background:#ff2e3f;border:5px solid #111;transform:rotate(4deg);box-shadow:5px 5px 0 #111;font-size:32px;letter-spacing:2px}}
"""


def card_body(sk: str, key: str) -> str:
    p = PACKS[key]
    md = RARITY[p["rarity"]][1]
    deco = ""
    if sk == "B":
        deco = bubbles(list(PACKS).index(key) + 21, 30, 640, 400, RARITY[p["rarity"]][0], True)
    if sk == "C":
        deco = (f'<div class="abs" style="left:190px;top:236px">{chest_svg(p, 270)}</div>'
                f'<img class="abs" src="{url(O2)}" style="left:40px;top:250px;width:70px;transform:rotate(-12deg)">'
                f'<img class="abs" src="{url(CASH)}" style="left:510px;top:280px;width:90px;transform:rotate(14deg)">')
    if sk == "D":
        deco = (f'<svg class="abs" style="left:40px;top:-40px" width="560" height="480" viewBox="0 0 560 480">'
                f'<polygon points="{star(14, 250, 160, 280, 250, .16, 5)}" fill="#fff6a0" stroke="#111" stroke-width="8" stroke-linejoin="round"/></svg>')
    rays = '<div class="abs rays"></div>' if sk in "ACD" else ""
    sheen = '<div class="abs sheen"></div>' if sk == "A" else ""
    # the hero: as big as fits its box, by the render's own shape
    rw, rh = Image.open(REN / (p["fish"] + ".png")).size
    box_w, box_h, box_top = 500, (230 if p["bonus"] else 270), 118
    if sk == "C":  # above the chest's lid, so the chest is seen
        box_w, box_h, box_top = 420, 170, 96
    k = min(box_w / rw, box_h / rh)
    hw, hh = rw * k, rh * k
    hero = fish(p, "hero", f"left:{(640 - hw) / 2 + 10:.0f}px;top:{box_top + (box_h - hh) / 2:.0f}px;width:{hw:.0f}px")
    chips = "".join(f'<div class="chip"><img src="{url(REN / (f + ".png"))}"><span>+ {n}</span></div>' for f, n in p["bonus"])
    edge = '<div class="abs edge"></div>' if sk == "B" else ""
    rows = (f'<div class="row f"><img class="ic" src="{url(REN / (p["fish"] + ".png"))}"><div><div class="big ink">COLOSSAL</div>'
            f'<div class="lab ink">{p["hero"]}</div><div class="earn ink">{p["earn"]}</div></div></div>'
            f'<div class="row o"><img class="ic" src="{url(O2)}"><div><div class="big ink">{p["oxy"]}</div><div class="lab ink">OXYGEN</div></div></div>'
            f'<div class="row c"><img class="ic" src="{url(CASH)}"><div><div class="big ink">{p["cash"]}</div><div class="lab ink">CASH</div></div></div>')
    foot = (f'<div class="boostT ink">WHOLE SERVER: x2 for {p["boost"]}!</div><div class="bchip o ink">x2 Oxygen</div>'
            f'<div class="bchip c ink">x2 Cash</div><div class="buy ink"><img src="{url(ROBUX)}">{p["price"]}</div>'
            f'<div class="once ink">One per player</div>')
    return (f'<div class="abs card" style="{vars_for(p)}"><div class="abs inner"></div>'
            f'<div class="abs heroArea">{rays}{sheen}{deco}{hero}</div>{edge}'
            f'<div class="abs title ink">{p["name"]}</div><div class="abs rar ink">COLOSSAL {p["rarity"].upper()}</div>'
            f'<div class="abs chips">{chips}</div><div class="abs rows">{rows}</div><div class="abs foot">{foot}</div>'
            f'<div class="abs tag ink">{p["tag"]}</div></div>')


def card_html(sk: str, key: str) -> str:
    return head(CARD_W, CARD_H, card_css(sk, PACKS[key])) + card_body(sk, key) + "</body></html>"


# ------------------------------------------------------------------------------------------- the popup and the corner
def popup_html(sk: str, key: str) -> str:
    """the pack's own window, the corner icon's press (today it opens the Shop at the card): the card on a dimmed game"""
    p = PACKS[key]
    back = ROOT / "docs/attachments/great-white-pack-and-x4.jpg"
    css = card_css(sk, p) + f"""
.dim{{inset:0;background:url("{url(back)}") 70% 20%/240% auto;filter:blur(6px) brightness(.45)}}
.pop{{left:80px;top:150px;width:{CARD_W}px;height:{CARD_H}px;transform:scale(.92);transform-origin:0 0}}
.head{{left:0;right:0;top:34px;text-align:center;font-size:72px;--sw:12px;color:#fff;font-family:{THEMES[sk]['font']};letter-spacing:2px}}
.x{{left:1104px;top:126px;width:76px;height:76px;border-radius:18px;background:#ff3d55;border:5px solid #1a1230;font:52px/62px Fredoka;
 color:#fff;text-align:center}}"""
    title = {"A": "STARTER OFFER!", "B": "STARTER OFFER", "C": "STARTER PACK!", "D": "STARTER PACK!"}[sk]
    return (head(1280, 720, css) + f'<div class="abs dim"></div><div class="abs head ink" style="{vars_for(p)}">{title}</div>'
            f'<div class="abs pop">{card_body(sk, key)}</div><div class="abs x ink">X</div></body></html>')


def corner_html(sk: str, key: str) -> str:
    """the round icon at the screen's top right (UI/PackIcon), drawn three times its size (108 px in game)"""
    p = PACKS[key]
    lt, md, dk, dp = RARITY[p["rarity"]]
    inner = icon_html(sk, key).split("<body>", 1)[1].replace("</body></html>", "")
    icss = icon_html(sk, key).split("<style>", 1)[1].split("</style>", 1)[0]
    font = THEMES[sk]["font"]
    ring = {"A": "#ffc81e", "B": md, "C": "#ffc21c", "D": "#111"}[sk]
    glow = f"box-shadow:0 0 18px {md},0 0 40px {md};" if sk == "B" else "box-shadow:0 8px 0 #1a1230;"
    css = icss + f"""
.circ{{left:34px;top:60px;width:340px;height:340px;border-radius:50%;overflow:hidden;border:12px solid {ring};{glow}}}
.circ .sc{{left:-98px;top:-98px;transform:scale(1.04);transform-origin:256px 256px;width:512px;height:512px}}
.top{{left:0;right:0;top:12px;text-align:center}}
.top span{{display:inline-block;padding:8px 22px 4px;border-radius:24px;background:#ffd13a;color:#fff;border:6px solid #1a1230;
 font:40px {font};--sw:9px;transform:rotate(-4deg)}}
.bot{{left:0;right:0;top:380px;text-align:center;font:52px {font};color:#fff;--sw:11px;letter-spacing:1px}}"""
    return (head(408, 460, css) + f'<div class="abs circ"><div class="abs sc">{inner}</div></div>'
            f'<div class="abs top"><span class="ink">{p["corner"] if key != "Starter" else "STARTER PACK!"}</span></div>'
            f'<div class="abs bot ink">{p["hero"].upper().replace("THE ", "")}!</div></body></html>')


# ------------------------------------------------------------------------------------------------------------ shooting
def shoot(html: str, name: str, w: int, h: int) -> Path:
    page, png = PAGES / f"{name}.html", PAGES / f"{name}.png"
    page.write_text(html, encoding="utf-8")
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", f"--window-size={w},{h}", "--default-background-color=00000000",
                    "--virtual-time-budget=1500", f"--screenshot={png}", url(page)],
                   check=True, capture_output=True)
    return png


def font(size: int, name: str = "FredokaOne-Regular.ttf") -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(FONTS / name), size)


def sheet(sk: str, shots: dict) -> Image.Image:
    """one style: the 4 icons big, then at 150 and 64 px (their sizes in a prompt and a list), the corner icon, the popup
    and the 4 cards"""
    W = 2440
    im = Image.new("RGB", (W, 3060), (24, 22, 36))
    d = ImageDraw.Draw(im)
    title, line = STYLES[sk]
    d.text((50, 30), f"PACKS RESTYLE · STYLE {sk}: {title}", font=font(64), fill=(255, 255, 255))
    d.text((52, 112), line + ". Mock-up drawn by code; the in-game card works its numbers out live.", font=font(28),
           fill=(190, 186, 210))
    y = 180
    for i, key in enumerate(PACKS):
        ic = Image.open(shots[("icon", key)]).convert("RGBA")
        x = 50 + i * 590
        im.paste(ic, (x, y), ic)
        sm, tiny = ic.resize((150, 150), Image.LANCZOS), ic.resize((64, 64), Image.LANCZOS)
        im.paste(sm, (x + 10, y + 530), sm)
        im.paste(tiny, (x + 180, y + 616), tiny)
        d.text((x + 262, y + 600), f"{PACKS[key]['name']}\n{PACKS[key]['price']} Robux", font=font(26), fill=(230, 228, 240))
    d.text((60, y + 700), "512 px store icon, then 150 and 64 px as Roblox's prompt and lists show it", font=font(24),
           fill=(150, 146, 170))
    y = 940
    pop = Image.open(shots[("popup", "Starter")]).convert("RGBA")
    pop = pop.resize((1280 * 1500 // 1280, 720 * 1500 // 1280), Image.LANCZOS)
    im.paste(pop, (50, y), pop)
    cor = Image.open(shots[("corner", "Starter")]).convert("RGBA")
    im.paste(cor, (1620, y + 40), cor)
    cs = cor.resize((cor.width // 3, cor.height // 3), Image.LANCZOS)
    im.paste(cs, (2080, y + 380), cs)
    d.text((1620, y + 520), "the corner icon (PackIcon), 3x and at its\nin-game 108 px; the popup is what it could open",
           font=font(24), fill=(150, 146, 170))
    y = 1840
    for i, key in enumerate(PACKS):
        c = Image.open(shots[("card", key)]).convert("RGBA")
        c = c.resize((c.width * 1150 // CARD_W, c.height * 1150 // CARD_W), Image.LANCZOS)
        im.paste(c, (50 + (i % 2) * 1190, y + (i // 2) * 600), c)
    return im


def main() -> None:
    shots = {}
    for sk in STYLES:
        for key in PACKS:
            shots[(sk, "icon", key)] = shoot(icon_html(sk, key), f"{sk}_icon_{key}", 512, 512)
            shots[(sk, "card", key)] = shoot(card_html(sk, key), f"{sk}_card_{key}", CARD_W, CARD_H)
        shots[(sk, "popup", "Starter")] = shoot(popup_html(sk, "Starter"), f"{sk}_popup_Starter", 1280, 720)
        shots[(sk, "corner", "Starter")] = shoot(corner_html(sk, "Starter"), f"{sk}_corner_Starter", 408, 460)
        mine = {k[1:]: v for k, v in shots.items() if k[0] == sk}
        sheet(sk, mine).save(OUT / f"style-{sk}-{STYLES[sk][0].lower().replace(' ', '-')}.png")
        for key in PACKS:  # the icons by themselves, as they would be uploaded
            Image.open(mine[("icon", key)]).save(OUT / f"icons/{sk}-{key}.png") if (OUT / "icons").exists() else None
        print("style", sk, "done", flush=True)
    overview(shots)


def overview(shots: dict) -> None:
    """the four styles side by side: the Kraken's icon and card in each, and the four icons small, now and in the style"""
    W, col = 2480, 610
    im = Image.new("RGB", (W, 1640), (24, 22, 36))
    d = ImageDraw.Draw(im)
    d.text((40, 26), "RIDE A FISH · PACKS RESTYLE: FOUR STYLES", font=font(60), fill=(255, 255, 255))
    d.text((42, 102), "Each column one style: the Kraken Pack's store icon, its Shop card, and all four icons at prompt size. "
           "Bottom: today's icons.", font=font(26), fill=(190, 186, 210))
    now = Image.open(ROOT / "tools/robux/icons/pack-sheet.png").convert("RGB")
    for i, sk in enumerate(STYLES):
        x = 30 + i * col
        d.text((x + 10, 160), f"{sk}  {STYLES[sk][0]}", font=font(40), fill=(255, 214, 72))
        ic = Image.open(shots[(sk, "icon", "Kraken")]).convert("RGBA").resize((440, 440), Image.LANCZOS)
        im.paste(ic, (x + 70, 220), ic)
        c = Image.open(shots[(sk, "card", "Kraken")]).convert("RGBA")
        c = c.resize((580, 580 * CARD_H // CARD_W), Image.LANCZOS)
        im.paste(c, (x + 2, 690), c)
        for j, key in enumerate(PACKS):
            s = Image.open(shots[(sk, "icon", key)]).convert("RGBA").resize((132, 132), Image.LANCZOS)
            im.paste(s, (x + 6 + j * 146, 1000), s)
    d.text((40, 1170), "TODAY", font=font(34), fill=(160, 156, 180))
    now = now.resize((now.width * 380 // now.height, 380), Image.LANCZOS)
    im.paste(now, (40, 1220))
    d.text((40 + now.width + 40, 1230), "Prices as on sale: 49 / 79 / 149 / 299 Robux.\nFrames in the hero's rarity: "
           "Epic, Legendary, Mythic, Secret (rainbow).\nEvery badge is true: see docs/design/packs-restyle.md, "
           "Value framing.\nMock-ups only: no game code, nothing uploaded.", font=font(28), fill=(220, 218, 232))
    im.save(OUT / "overview.png")


if __name__ == "__main__":
    (OUT / "icons").mkdir(exist_ok=True)
    main()

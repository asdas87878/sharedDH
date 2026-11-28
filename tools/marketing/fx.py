"""Painted touches for the game-page pictures, drawn by code over our own renders (tools/marketing/hero_render.py):
water gradients, light shafts, bubbles, sand bursts, speed lines, cash bursts, glow and outline round a hero, a colour
punch. Used by tools/marketing/compose.py. Pillow and numpy only."""
import math
import random

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter


def hexrgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def gradient(size, stops):
    """vertical gradient; stops: [(0..1, "#hex"), ...]"""
    w, h = size
    ys = np.linspace(0, 1, h)
    cols = np.zeros((h, 3))
    pos = [s[0] for s in stops]
    rgb = np.array([hexrgb(s[1]) for s in stops], float)
    for c in range(3):
        cols[:, c] = np.interp(ys, pos, rgb[:, c])
    arr = np.repeat(cols[:, None, :], w, axis=1)
    return Image.fromarray(arr.astype(np.uint8), "RGB").convert("RGBA")


def radial(size, centre, radius, colour, strength=1.0):
    """a soft round light, as an RGBA layer to add"""
    w, h = size
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.sqrt((xx - centre[0]) ** 2 + (yy - centre[1]) ** 2) / radius
    a = np.clip(1 - d, 0, 1) ** 2 * strength
    layer = np.zeros((h, w, 4))
    layer[..., :3] = hexrgb(colour)
    layer[..., 3] = a * 255
    return Image.fromarray(layer.astype(np.uint8), "RGBA")


def shafts(size, origin, n=7, spread=70, length=1.6, colour="#ffffff", alpha=70, seed=1, blur=18, width=(0.03, 0.08)):
    """light shafts fanning down from `origin` (sunlight through the surface)"""
    rnd = random.Random(seed)
    w, h = size
    mask = Image.new("L", size, 0)
    d = ImageDraw.Draw(mask)
    L = length * max(w, h)
    for i in range(n):
        ang = math.radians(90 + (i / max(1, n - 1) - 0.5) * spread + rnd.uniform(-4, 4))
        half = rnd.uniform(*width)
        a = int(alpha * rnd.uniform(0.5, 1.0))
        p0 = origin
        p1 = (origin[0] + L * math.cos(ang - half), origin[1] + L * math.sin(ang - half))
        p2 = (origin[0] + L * math.cos(ang + half), origin[1] + L * math.sin(ang + half))
        d.polygon([p0, p1, p2], fill=a)
    layer = soft(mask, colour, blur)
    # fade along the length
    fade = gradient(size, [(0, "#ffffff"), (1, "#000000")]).convert("L")
    layer.putalpha(ImageChops.multiply(layer.getchannel("A"), fade))
    return layer


def bubbles(size, n, seed=2, box=None, rmin=4, rmax=26, colour="#ffffff", alpha=200):
    """round bubbles: a thin bright ring, a faint fill and a highlight"""
    rnd = random.Random(seed)
    w, h = size
    x0, y0, x1, y1 = box or (0, 0, w, h)
    S = 3  # drawn big, shrunk, for smooth edges
    layer = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    c = hexrgb(colour)
    for _ in range(n):
        r = rnd.uniform(rmin, rmax) ** 1.0
        r = rmin + (rmax - rmin) * rnd.random() ** 2.2
        x, y = rnd.uniform(x0, x1), rnd.uniform(y0, y1)
        R = r * S
        d.ellipse([x * S - R, y * S - R, x * S + R, y * S + R], fill=(*c, alpha // 6), outline=(*c, alpha),
                  width=max(2, int(R * 0.16)))
        hr = R * 0.32
        hx, hy = x * S - R * 0.38, y * S - R * 0.38
        d.ellipse([hx - hr, hy - hr, hx + hr, hy + hr], fill=(*c, min(255, alpha + 40)))
    return layer.resize(size, Image.LANCZOS)


def soft(mask, colour, blur):
    """one colour through a blurred mask (blurring an RGBA layer itself greys its edges)"""
    layer = Image.new("RGBA", mask.size, (*hexrgb(colour), 0))
    layer.putalpha(mask.filter(ImageFilter.GaussianBlur(blur)) if blur else mask)
    return layer


def puffs(size, spots, seed=3, colour="#f3e6c0", alpha=170, blur=10):
    """sand bursts: clusters of soft round puffs; spots: [(x, y, radius, count)]"""
    rnd = random.Random(seed)
    mask = Image.new("L", size, 0)
    d = ImageDraw.Draw(mask)
    for x, y, rad, count in spots:
        for _ in range(count):
            r = rad * rnd.uniform(0.25, 0.6)
            px, py = x + rnd.gauss(0, rad * 0.55), y + rnd.gauss(0, rad * 0.25)
            d.ellipse([px - r, py - r, px + r, py + r], fill=max(int(alpha * rnd.uniform(0.5, 1)), 0))
    return soft(mask, colour, blur)


def chunks(size, spots, seed=4, colours=("#e8d7a8", "#cdb98a", "#f2a65a"), n=10, smin=6, smax=22):
    """little flying blocks of sand and coral (their flying rocks, in our cubes)"""
    rnd = random.Random(seed)
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for x, y, rad in spots:
        for _ in range(n):
            s = rnd.uniform(smin, smax)
            px, py = x + rnd.gauss(0, rad), y + rnd.gauss(0, rad * 0.5)
            ang = rnd.uniform(0, math.pi / 2)
            col = hexrgb(rnd.choice(colours))
            pts = [(px + s * math.cos(ang + k * math.pi / 2), py + s * math.sin(ang + k * math.pi / 2)) for k in range(4)]
            d.polygon(pts, fill=(*col, 255))
            top = [pts[0], pts[1], ((pts[0][0] + pts[1][0]) / 2, (pts[0][1] + pts[1][1]) / 2 - s * 0.3)]
            d.polygon(top, fill=(255, 255, 255, 90))
    return layer


def speed_lines(size, centre, n=60, seed=5, colour="#ffffff", alpha=150, inner=0.45):
    """white streaks from the edges toward the middle (the head-on charge)"""
    rnd = random.Random(seed)
    w, h = size
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    R = math.hypot(w, h)
    for _ in range(n):
        a = rnd.uniform(0, 2 * math.pi)
        r0 = R * rnd.uniform(inner, inner + 0.25)
        half = rnd.uniform(0.002, 0.008)
        p0 = (centre[0] + r0 * math.cos(a), centre[1] + r0 * math.sin(a))
        p1 = (centre[0] + R * math.cos(a - half), centre[1] + R * math.sin(a - half))
        p2 = (centre[0] + R * math.cos(a + half), centre[1] + R * math.sin(a + half))
        d.polygon([p0, p1, p2], fill=(*hexrgb(colour), int(alpha * rnd.uniform(0.4, 1))))
    return layer.filter(ImageFilter.GaussianBlur(1.2))


def glow(alpha, radius, colour, strength=1.0):
    """a soft glow round a shape (from its alpha), as an RGBA layer"""
    a = alpha.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(radius))
    a = a.point(lambda v: min(255, int(v * strength)))
    layer = Image.new("RGBA", alpha.size, (*hexrgb(colour), 0))
    layer.putalpha(a)
    return layer


def outline(alpha, width, colour):
    """a hard outline round a shape, behind it"""
    a = alpha.point(lambda v: 255 if v > 100 else 0)
    k = width * 2 + 1
    while k > 0:  # MaxFilter sizes must be odd and not huge: grow in steps
        step = min(k, 15) if min(k, 15) % 2 else min(k, 15) - 1
        a = a.filter(ImageFilter.MaxFilter(step))
        k -= step - 1
        if step <= 1:
            break
    a = a.filter(ImageFilter.GaussianBlur(0.8))
    layer = Image.new("RGBA", alpha.size, (*hexrgb(colour), 0))
    layer.putalpha(a)
    return layer


def punch(img, sat=1.25, contrast=1.08, bright=1.0):
    rgb = img.convert("RGB")
    rgb = ImageEnhance.Color(rgb).enhance(sat)
    rgb = ImageEnhance.Contrast(rgb).enhance(contrast)
    rgb = ImageEnhance.Brightness(rgb).enhance(bright)
    return rgb


def vignette(img, strength=0.25, colour="#03203f"):
    w, h = img.size
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.sqrt(((xx - w / 2) / (w / 2)) ** 2 + ((yy - h / 2) / (h / 2)) ** 2) / math.sqrt(2)
    a = (np.clip(d - 0.45, 0, 1) / 0.55) ** 1.6 * strength * 255
    layer = np.zeros((h, w, 4))
    layer[..., :3] = hexrgb(colour)
    layer[..., 3] = a
    out = img.convert("RGBA")
    out.alpha_composite(Image.fromarray(layer.astype(np.uint8), "RGBA"))
    return out


def place(canvas, sprite, centre, height=None, width=None):
    """paste an RGBA sprite (cropped to its content) scaled to a height or width, its middle at centre"""
    sprite = sprite.crop(sprite.getbbox())
    k = (height / sprite.height) if height else (width / sprite.width)
    sprite = sprite.resize((max(1, int(sprite.width * k)), max(1, int(sprite.height * k))), Image.LANCZOS)
    x, y = int(centre[0] - sprite.width / 2), int(centre[1] - sprite.height / 2)
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    layer.paste(sprite, (x, y), sprite)
    return layer


def burst(size, sprite, origin, n=24, seed=8, reach=(0.15, 0.6), smin=50, smax=170, spread=(200, 340), blur_small=True):
    """copies of a sprite (the game's cash icon) flying out of `origin`, turned at random, the far/small ones softer;
    spread is the range of directions in degrees (0 = right, 270 = straight up)"""
    rnd = random.Random(seed)
    w, h = size
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    src = sprite.crop(sprite.getbbox())
    for _ in range(n):
        ang = math.radians(rnd.uniform(*spread))
        dist = rnd.uniform(*reach) * max(w, h)
        s = rnd.uniform(smin, smax) * (0.6 + 0.7 * dist / (reach[1] * max(w, h)))
        k = s / max(src.size)
        sp = src.resize((max(1, int(src.width * k)), max(1, int(src.height * k))), Image.LANCZOS)
        sp = sp.rotate(rnd.uniform(-60, 60), expand=True, resample=Image.BICUBIC)
        if blur_small and s < (smin + smax) / 2.5:
            sp = sp.filter(ImageFilter.GaussianBlur(1.5))
        x = origin[0] + dist * math.cos(ang) - sp.width / 2
        y = origin[1] + dist * math.sin(ang) - sp.height / 2
        one = Image.new("RGBA", size, (0, 0, 0, 0))
        one.paste(sp, (int(x), int(y)), sp)  # pasted alone, then laid over, so overlapping notes stack properly
        layer.alpha_composite(one)
    return layer


def sparkles(size, n, seed=9, box=None, rmin=10, rmax=34, colour="#fff7c2", alpha=230):
    """four-pointed glints"""
    rnd = random.Random(seed)
    w, h = size
    x0, y0, x1, y1 = box or (0, 0, w, h)
    mask = Image.new("L", size, 0)
    d = ImageDraw.Draw(mask)
    for _ in range(n):
        r = rnd.uniform(rmin, rmax)
        x, y = rnd.uniform(x0, x1), rnd.uniform(y0, y1)
        t = r * 0.18
        d.polygon([(x, y - r), (x + t, y - t), (x + r, y), (x + t, y + t), (x, y + r), (x - t, y + t), (x - r, y),
                   (x - t, y - t)], fill=alpha)
    return soft(mask, colour, 0.8)

#!/usr/bin/env python3
"""Generate all 16x16 textures for the is_mobs mod (self-drawn, no external media)."""
import os, random
from PIL import Image, ImageDraw

random.seed(1337)
OUT = "/home/raphael/luanti-master/games/Industrial-Survival/mods/is_mobs/textures"
os.makedirs(OUT, exist_ok=True)


def hexc(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def shade(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c)


def noise_fill(img, base, amp=14, density=0.35):
    px = img.load()
    for y in range(16):
        for x in range(16):
            f = 1.0 + random.uniform(-amp, amp) / 100.0
            px[x, y] = shade(base, f) + (255,)


def speckle(img, color, n):
    px = img.load()
    for _ in range(n):
        px[random.randrange(16), random.randrange(16)] = color + (255,)


def make_side(base, fur):
    """Body side texture with a simple eye pair."""
    img = Image.new("RGBA", (16, 16))
    noise_fill(img, hexc(base), amp=16)
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 15, 2], fill=shade(hexc(base), 1.18) + (255,))   # darker back ridge
    d.rectangle([0, 13, 15, 15], fill=shade(hexc(base), 0.82) + (255,))  # belly shade
    speckle(img, shade(hexc(fur), 0.75), 10)
    # eyes roughly one third down
    ex = [4, 11]
    for x in ex:
        d.rectangle([x, 6, x + 1, 7], fill=(20, 20, 24, 255))
        d.point((x, 6), fill=(240, 240, 240, 255))
    return img


def make_top(base, fur):
    img = Image.new("RGBA", (16, 16))
    noise_fill(img, hexc(base), amp=14)
    d = ImageDraw.Draw(img)
    for i in range(1, 16, 3):
        d.line([(i, 0), (i, 15)], fill=shade(hexc(fur), 0.85) + (255,))
    speckle(img, shade(hexc(fur), 1.15), 12)
    return img


def make_fur(base):
    """Fine fur overlay used once the animal matures."""
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    col = shade(hexc(base), 1.25)
    for y in range(0, 16, 2):
        for x in range(0, 16, 2):
            if random.random() < 0.55:
                d.line([(x, y), (x, min(15, y + 2))], fill=col + (190,))
    for _ in range(30):
        d.point((random.randrange(16), random.randrange(16)),
                fill=shade(hexc(base), 0.7) + (200,))
    return img


SPECIES = {
    "chicken": ("#efe2b4", "#d9c07a"),
    "rabbit":  ("#a99a86", "#8c7d6a"),
    "cow":     ("#efe9df", "#3b3b3b"),
    "pig":     ("#e7a2ad", "#c77f8c"),
    "wolf":    ("#9aa0a6", "#6d747c"),
    "fox":     ("#d97a34", "#a8531c"),
    # nachgereicht (Raphael am 2026-11-07): die uebrigen geplanten Arten
    "bear":    ("#8b5e3c", "#5c3a22"),
    "cat":     ("#b9b3a6", "#7d7669"),
    "dog":     ("#a9825c", "#6f5233"),
    "lion":    ("#d9b06a", "#a67c3a"),
    "boar":    ("#6f6257", "#453d35"),
    "deer":    ("#a87f52", "#6d4f2e"),
}

for tier, (base, fur) in SPECIES.items():
    make_side(base, fur).save(f"{OUT}/is_mobs_{tier}_side.png")
    make_top(base, fur).save(f"{OUT}/is_mobs_{tier}_top.png")
    make_fur(base).save(f"{OUT}/is_mobs_{tier}_fur.png")


def flat(base, detail=None, fn=None):
    img = Image.new("RGBA", (16, 16))
    noise_fill(img, hexc(base), amp=12)
    if fn:
        fn(img, ImageDraw.Draw(img))
    return img


# --- item textures -----------------------------------------------------------
flat("#b4443c", fn=lambda i, d: (
    d.rectangle([3, 4, 12, 12], outline=(120, 40, 40, 255)),
    d.line([(8, 4), (8, 12)], fill=(150, 60, 60, 255)))).save(f"{OUT}/is_mobs_meat_raw.png")

flat("#7a4a25", fn=lambda i, d: (
    d.rectangle([3, 4, 12, 12], outline=(60, 35, 18, 255)),
    d.line([(8, 4), (8, 12)], fill=(90, 55, 28, 255)))).save(f"{OUT}/is_mobs_meat_cooked.png")

flat("#c39a5f", fn=lambda i, d: d.rectangle([2, 3, 13, 13], outline=(150, 115, 65, 255))
     ).save(f"{OUT}/is_mobs_leather.png")

def fert(i, d):
    for _ in range(26):
        x, y = random.randrange(2, 14), random.randrange(2, 14)
        d.rectangle([x, y, x + 1, y + 1], fill=(60, 40, 22, 255))
flat("#5a3d22", fn=fert).save(f"{OUT}/is_mobs_bio_fertilizer.png")

def feed(i, d):
    for _ in range(24):
        x, y = random.randrange(1, 15), random.randrange(1, 15)
        d.point((x, y), fill=(210, 180, 70, 255))
    d.rectangle([3, 8, 12, 13], fill=(196, 158, 60, 255))
flat("#d9c24a", fn=feed).save(f"{OUT}/is_mobs_animal_feed.png")

# --- spawn eggs --------------------------------------------------------------
for tier, (base, fur) in SPECIES.items():
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([4, 2, 11, 14], fill=(240, 236, 220, 255), outline=(180, 176, 160, 255))
    d.ellipse([5, 5, 10, 11], fill=hexc(base) + (255,))
    for _ in range(10):
        d.point((random.randrange(5, 11), random.randrange(5, 12)),
                fill=hexc(fur) + (255,))
    img.save(f"{OUT}/is_mobs_{tier}_egg.png")

print("textures written:", len(os.listdir(OUT)))

#!/usr/bin/env python3
"""Generate the 16x16 textures for the is_powerarmor mod.

Everything is drawn from scratch with PIL: no external image files.
Pieces get three icons each (inventory / worn armour overlay / preview),
modules and the power dock one icon per face.
"""
import os
from PIL import Image, ImageDraw

S = 16
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "textures")
os.makedirs(OUT, exist_ok=True)

STEEL = (150, 158, 172, 255)
STEEL_L = (196, 203, 214, 255)
STEEL_D = (96, 104, 118, 255)
EDGE = (44, 49, 58, 255)
RUST = (122, 78, 48, 255)
ORANGE = (255, 138, 26, 255)
GLOW = (255, 214, 120, 255)
GLASS = (34, 52, 74, 255)


def new():
    return Image.new("RGBA", (S, S), (0, 0, 0, 0))


def save(img, name):
    img.save(os.path.join(OUT, name))
    return name


def plate(d, x0, y0, x1, y1):
    """A metal plate with a dark outline, light top edge and rivets."""
    d.rectangle([x0, y0, x1, y1], fill=STEEL, outline=EDGE)
    d.line([x0 + 1, y0 + 1, x1 - 1, y0 + 1], fill=STEEL_L)
    d.line([x0 + 1, y1 - 1, x1 - 1, y1 - 1], fill=STEEL_D)


def rivet(d, x, y):
    d.point((x, y), fill=STEEL_L)
    d.point((x, y + 1), fill=EDGE)


def helmet(img):
    d = ImageDraw.Draw(img)
    # dome
    d.ellipse([3, 1, 12, 12], fill=STEEL, outline=EDGE)
    d.ellipse([4, 2, 11, 11], fill=STEEL)
    # visor
    d.rectangle([4, 6, 11, 9], fill=GLASS, outline=EDGE)
    d.line([5, 7, 10, 7], fill=(90, 140, 190, 255))
    # chin / neck ring
    d.rectangle([4, 11, 11, 12], fill=STEEL_D, outline=EDGE)
    d.rectangle([6, 13, 9, 14], fill=STEEL_D, outline=EDGE)
    # accent
    d.rectangle([7, 4, 8, 4], fill=ORANGE)
    d.point((4, 3), fill=STEEL_L)
    rivet(d, 5, 12)
    rivet(d, 10, 12)


def chestplate(img):
    d = ImageDraw.Draw(img)
    # shoulders
    d.rectangle([0, 3, 4, 7], fill=STEEL, outline=EDGE)
    d.rectangle([11, 3, 15, 7], fill=STEEL, outline=EDGE)
    # torso
    plate(d, 3, 2, 12, 14)
    d.rectangle([4, 8, 11, 13], fill=STEEL_D, outline=EDGE)
    # energy core
    d.rectangle([7, 5, 8, 6], fill=ORANGE)
    d.rectangle([6, 6, 9, 7], fill=ORANGE)
    d.point((7, 6), fill=GLOW)
    d.point((8, 6), fill=GLOW)
    # seams + rivets
    d.line([3, 11, 12, 11], fill=EDGE)
    rivet(d, 1, 4)
    rivet(d, 14, 4)
    rivet(d, 4, 3)
    rivet(d, 11, 3)


def leggings(img):
    d = ImageDraw.Draw(img)
    plate(d, 3, 2, 12, 6)
    d.rectangle([3, 6, 6, 14], fill=STEEL, outline=EDGE)
    d.rectangle([9, 6, 12, 14], fill=STEEL, outline=EDGE)
    d.line([5, 7, 5, 13], fill=STEEL_L)
    d.line([10, 7, 10, 13], fill=STEEL_L)
    d.line([3, 5, 12, 5], fill=ORANGE)
    rivet(d, 4, 3)
    rivet(d, 11, 3)


def boots(img):
    d = ImageDraw.Draw(img)
    plate(d, 3, 4, 7, 13)
    plate(d, 8, 4, 12, 13)
    d.rectangle([2, 12, 7, 14], fill=STEEL_D, outline=EDGE)
    d.rectangle([8, 12, 13, 14], fill=STEEL_D, outline=EDGE)
    d.line([3, 12, 7, 12], fill=RUST)
    d.line([8, 12, 12, 12], fill=RUST)
    d.line([4, 5, 4, 6], fill=ORANGE)
    d.line([9, 5, 9, 6], fill=ORANGE)
    rivet(d, 5, 5)
    rivet(d, 10, 5)


def module_icon(img, tint):
    d = ImageDraw.Draw(img)
    # board
    d.rectangle([1, 1, 14, 14], fill=(28, 34, 42, 255), outline=EDGE)
    d.rectangle([2, 2, 13, 13], outline=STEEL_D)
    # pins
    for x in range(3, 13, 2):
        d.point((x, 0), fill=STEEL_L)
        d.point((x, 15), fill=STEEL_L)
    # chip body
    d.rectangle([4, 5, 11, 11], fill=STEEL, outline=EDGE)
    d.rectangle([5, 6, 10, 10], fill=tint, outline=(255, 255, 255, 40))
    # highlight
    d.point((6, 7), fill=GLOW)


def dock_face(img, front=False):
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 15, 15], fill=(52, 58, 68, 255))
    for x in range(0, 16, 4):
        d.line([x, 0, x, 15], fill=(44, 49, 58, 255))
    d.rectangle([1, 1, 14, 14], outline=EDGE)
    if front:
        d.rectangle([2, 3, 13, 9], fill=(24, 28, 34, 255), outline=EDGE)
        d.line([4, 5, 11, 5], fill=ORANGE)
        d.line([4, 7, 11, 7], fill=ORANGE)
        d.rectangle([5, 11, 10, 12], fill=STEEL, outline=EDGE)
        d.point((6, 11), fill=GLOW)
        d.point((9, 11), fill=GLOW)
    else:
        d.rectangle([3, 3, 12, 12], fill=STEEL_D, outline=EDGE)
        d.line([5, 4, 10, 4], fill=STEEL_L)


def main():
    made = []

    for part, fn in (("helmet", helmet), ("chestplate", chestplate),
                     ("leggings", leggings), ("boots", boots)):
        for prefix in ("inv", "armor", "preview"):
            img = new()
            fn(img)
            made.append(save(img, "is_powerarmor_%s_%s.png" % (prefix, part)))

    for name, tint in (("oxygen", (74, 200, 255, 255)),
                       ("light", (255, 236, 96, 255)),
                       ("protection", (140, 190, 255, 255)),
                       ("speed", (120, 240, 140, 255))):
        img = new()
        module_icon(img, tint)
        made.append(save(img, "is_powerarmor_module_%s.png" % name))

    for name, front in (("dock_top", False), ("dock_side", False), ("dock_front", True)):
        img = new()
        dock_face(img, front)
        made.append(save(img, "is_powerarmor_%s.png" % name))

    for m in made:
        print("wrote", m)


if __name__ == "__main__":
    main()

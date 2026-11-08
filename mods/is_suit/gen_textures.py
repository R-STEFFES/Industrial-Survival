#!/usr/bin/env python3
"""Generate 16x16 textures for the is_suit mod (grayscale bases that get
tinted in-game via ^[multiply:<color>)."""
import os
from PIL import Image, ImageDraw

S = 16
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "textures")
os.makedirs(OUT, exist_ok=True)

# Palette for the base (kept bright so ^[multiply:color] reads well)
EDGE = (60, 60, 70, 255)
BODY = (225, 228, 236, 255)
HIGH = (255, 255, 255, 255)
DARK = (150, 155, 165, 255)


def newimg():
    return Image.new("RGBA", (S, S), (0, 0, 0, 0))


def save(img, name):
    img.save(os.path.join(OUT, name))


def px(d, x, y, c):
    d.point((x, y), fill=c)


def helm_shape(d):
    # dome
    for y in range(3, 12):
        w = 0
        if y < 5:
            w = 3
        elif y < 7:
            w = 5
        elif y < 10:
            w = 6
        else:
            w = 6
        for x in range(8 - w, 8 + w):
            d.point((x, y), fill=BODY)
    # outline
    for x in range(5, 11):
        d.point((x, 2), fill=EDGE)
    d.point((4, 3), fill=EDGE); d.point((11, 3), fill=EDGE)
    d.point((3, 4), fill=EDGE); d.point((12, 4), fill=EDGE)
    d.point((2, 5), fill=EDGE); d.point((13, 5), fill=EDGE)
    d.point((2, 6), fill=EDGE); d.point((13, 6), fill=EDGE)
    d.point((2, 7), fill=EDGE); d.point((13, 7), fill=EDGE)
    d.point((2, 8), fill=EDGE); d.point((13, 8), fill=EDGE)
    # visor
    for x in range(4, 12):
        d.point((x, 8), fill=(40, 45, 60, 255))
    for x in range(5, 11):
        d.point((x, 9), fill=(40, 45, 60, 255))
    # neck base
    for x in range(4, 12):
        d.point((x, 11), fill=EDGE)
    for x in range(5, 11):
        d.point((x, 10), fill=DARK)
    # highlight
    d.point((6, 4), fill=HIGH); d.point((9, 4), fill=HIGH)


def chest_shape(d):
    # shoulders + torso
    for y in range(3, 14):
        if y == 3:
            xs = range(3, 13)
        elif y == 4:
            xs = range(2, 14)
        elif y < 12:
            xs = range(4, 12)
        else:
            xs = range(5, 11)
        for x in xs:
            d.point((x, y), fill=BODY)
    # outline
    for x in range(3, 13):
        d.point((x, 2), fill=EDGE)
    d.point((2, 3), fill=EDGE); d.point((13, 3), fill=EDGE)
    d.point((1, 4), fill=EDGE); d.point((14, 4), fill=EDGE)
    for y in range(5, 13):
        d.point((3, y), fill=EDGE); d.point((12, y), fill=EDGE)
    # chest detail (oxygen gauge)
    d.rectangle((6, 5, 9, 7), outline=EDGE)
    d.point((7, 6), fill=(60, 160, 80, 255))
    d.point((8, 6), fill=(60, 160, 80, 255))
    # highlight
    d.point((5, 4), fill=HIGH); d.point((10, 4), fill=HIGH)


def legs_shape(d):
    # waistband
    for x in range(4, 12):
        d.point((x, 3), fill=DARK)
        d.point((x, 4), fill=BODY)
    # two distinct legs with a clear 2px gap
    for y in range(5, 14):
        for x in (4, 5, 6):
            d.point((x, y), fill=BODY)
        for x in (9, 10, 11):
            d.point((x, y), fill=BODY)
    # waistband outline
    for x in range(4, 12):
        d.point((x, 2), fill=EDGE)
    # outer outline
    for y in range(3, 14):
        d.point((3, y), fill=EDGE); d.point((12, y), fill=EDGE)
    # inner outline on each leg, leaving 2px transparent gap
    for y in range(5, 14):
        d.point((6, y), fill=EDGE); d.point((9, y), fill=EDGE)
    # bottom hems
    for x in (4, 5, 6):
        d.point((x, 13), fill=EDGE)
    for x in (9, 10, 11):
        d.point((x, 13), fill=EDGE)
    # buckle + highlight
    d.point((5, 3), fill=(190, 150, 50, 255)); d.point((6, 3), fill=(190, 150, 50, 255))
    d.point((5, 6), fill=HIGH)


def boots_shape(d):
    # one boot, laced
    for y in range(4, 14):
        for x in range(4, 11):
            d.point((x, y), fill=BODY)
    # toe
    for x in range(10, 14):
        for y in range(9, 14):
            d.point((x, y), fill=BODY)
    # outline
    for x in range(4, 11):
        d.point((x, 3), fill=EDGE)
    for y in range(4, 15):
        d.point((3, y), fill=EDGE)
    for x in range(4, 14):
        d.point((x, 14), fill=EDGE)
    for y in range(9, 14):
        d.point((13, y), fill=EDGE)
    for x in range(11, 14):
        d.point((x, 8), fill=EDGE)
    # sole
    for x in range(4, 14):
        d.point((x, 13), fill=EDGE)
    # laces
    for y in (6, 8, 10):
        d.point((6, y), fill=DARK); d.point((7, y), fill=DARK)
    d.point((5, 5), fill=HIGH)


def tank_shape():
    img = newimg()
    d = ImageDraw.Draw(img)
    # metal cylinder, steel-gray with cyan band
    for y in range(2, 15):
        for x in range(5, 12):
            d.point((x, y), fill=(200, 205, 212, 255))
    # rounded top/bottom
    for x in range(6, 11):
        d.point((x, 1), fill=(200, 205, 212, 255))
        d.point((x, 15), fill=(180, 185, 192, 255))
    # valve
    d.rectangle((7, 0, 9, 2), fill=(120, 125, 135, 255))
    d.point((8, 0), fill=(90, 95, 105, 255))
    # band
    for x in range(5, 12):
        d.point((x, 7), fill=(0, 190, 220, 255))
        d.point((x, 8), fill=(0, 150, 190, 255))
    # label
    d.rectangle((6, 10, 10, 12), outline=(90, 95, 105, 255))
    d.point((7, 11), fill=(0, 170, 210, 255))
    d.point((8, 11), fill=(0, 170, 210, 255))
    d.point((9, 11), fill=(0, 170, 210, 255))
    # outline
    for y in range(2, 15):
        d.point((4, y), fill=EDGE); d.point((12, y), fill=EDGE)
    for x in range(5, 12):
        d.point((x, 1), fill=EDGE); d.point((x, 15), fill=EDGE)
    # highlight
    d.point((6, 3), fill=(255, 255, 255, 255)); d.point((6, 4), fill=(255, 255, 255, 255))
    return img


def filling_station_shape():
    img = newimg()
    d = ImageDraw.Draw(img)
    # machine casing
    for y in range(2, 14):
        for x in range(1, 15):
            d.point((x, y), fill=(190, 195, 205, 255))
    # outline
    for x in range(1, 15):
        d.point((x, 2), fill=EDGE); d.point((x, 13), fill=EDGE)
    for y in range(2, 14):
        d.point((0, y), fill=EDGE); d.point((14, y), fill=EDGE)
    # dark panel
    d.rectangle((2, 3, 8, 8), fill=(40, 45, 55, 255))
    # cyan level bar
    d.rectangle((3, 4, 7, 7), outline=(0, 190, 220, 255))
    d.rectangle((3, 6, 7, 7), fill=(0, 170, 210, 255))
    # tank hatch on right
    d.rectangle((10, 4, 12, 9), outline=(90, 95, 105, 255))
    d.point((11, 3), fill=(120, 125, 135, 255))
    # grill at bottom
    for x in range(3, 13, 2):
        d.point((x, 11), fill=(120, 125, 135, 255))
    # indicator lights
    d.point((10, 11), fill=(60, 200, 90, 255))
    d.point((12, 11), fill=(200, 120, 40, 255))
    return img


def main():
    # inventory icons
    icons = {
        "is_suit_inv_helmet.png": helm_shape,
        "is_suit_inv_chestplate.png": chest_shape,
        "is_suit_inv_leggings.png": legs_shape,
        "is_suit_inv_boots.png": boots_shape,
    }
    for name, fn in icons.items():
        img = newimg()
        d = ImageDraw.Draw(img)
        fn(d)
        save(img, name)
        # worn armor texture + preview use the same art
        save(img, name.replace("_inv_", "_armor_"))
        save(img, name.replace("_inv_", "_preview_"))
    save(tank_shape(), "is_suit_tank.png")
    save(filling_station_shape(), "is_suit_filling_station.png")
    print("wrote textures to", OUT)
    for f in sorted(os.listdir(OUT)):
        print(" ", f)


if __name__ == "__main__":
    main()

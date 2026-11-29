"""Build the original antialiased, RGBA TGA masks used by Shapes.lua."""
from pathlib import Path
import math
import struct

MEDIA = Path(__file__).resolve().parents[1] / "Media"
MEDIA.mkdir(exist_ok=True)


def tga(path, width, height, sample):
    header = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0,
                         width, height, 32, 0x28)
    pixels = bytearray()
    for y in range(height):
        for x in range(width):
            alpha = sum(sample(x + (sx + .5) / 4, y + (sy + .5) / 4)
                        for sy in range(4) for sx in range(4)) / 16
            pixels.extend((255, 255, 255, round(255 * alpha)))
    path.write_bytes(header + pixels)


def ring(x, y):
    cell = int(x // 32)
    if cell >= 9:
        return 0
    radius = (8, 18, 64)[cell // 3]
    border = cell % 3 + 1
    distance = math.hypot(x % 32 - 32, y - 32) / 32
    return 1 - border / radius <= distance <= 1


tga(MEDIA / "Circle.tga", 64, 64,
    lambda x, y: (x - 32) ** 2 + (y - 32) ** 2 <= 32 ** 2)
tga(MEDIA / "CornerEdges.tga", 512, 32, ring)

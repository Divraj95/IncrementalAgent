"""Bake the original pixel sprites. Run with Python 3 and Pillow from any directory.

Geometry is authored at the output resolution. The final one-pixel connected
contour preserves the silhouettes on both the ticket paper and the dirt track.
The game loads the baked PNGs and has no Python dependency.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

DESTINATION = Path(__file__).resolve().parents[2] / "art" / "racers"
INK = "#312e35"
EYE_LIGHT = "#fff6d9"
# Base, light, deep shadow, and muzzle / underbelly.
COATS = {
    "fox":      ("#cb6238", "#f89549", "#944234", "#ffdfac"),
    "badger":   ("#787a82", "#b1b5af", "#4a4a59", "#e7ddc1"),
    "hare":     ("#caa27e", "#efcba1", "#976e65", "#fff0d0"),
    "stag":     ("#ab7247", "#e9a85c", "#784c3f", "#ffe2ab"),
    "hedgehog": ("#9b684f", "#d39761", "#6b4944", "#e9c39a"),
    "boar":     ("#915a54", "#c48766", "#60404a", "#e5b995"),
    "squirrel": ("#bc6946", "#e69856", "#854b44", "#f5c995"),
    "wolf":     ("#7894a5", "#afc6bf", "#516579", "#e3ded1"),
}


class Canvas:
    """Small pixel canvas accepting space-separated x,y polygon vertices."""

    def __init__(self, size, offset=(0, 0)):
        self.image = Image.new("RGBA", size)
        self.draw = ImageDraw.Draw(self.image)
        self.offset = offset

    def polygon(self, color, path):
        vertices = []
        for pair in path.split():
            x, y = map(int, pair.split(","))
            vertices.append((x + self.offset[0], y + self.offset[1]))
        self.draw.polygon(vertices, fill=color)

    def pixel(self, x, y, color):
        self.draw.point((x + self.offset[0], y + self.offset[1]), fill=color)

    def outlined(self):
        silhouette = self.image.getchannel("A").filter(ImageFilter.MaxFilter(3))
        edge = Image.new("RGBA", self.image.size, INK)
        edge.putalpha(silhouette)
        edge.alpha_composite(self.image)
        return edge


def draw_legs(canvas, species, frame, coat, light, shadow):
    # Hip and shoulder positions stay attached to the body. Feet follow the
    # four poses of a gallop: reach, gather, extension and suspension.
    short = species in {"badger", "hedgehog", "boar", "squirrel"}
    hip = 17
    shoulder = 29
    length = 5 if short else 8
    if species == "stag":
        length = 10
    strides = [
        ((-4, -7), (3, 8)), ((1, 2), (0, 2)),
        ((4, 8), (-3, -6)), ((2, 4), (1, -2)),
    ]
    for far, step in ((True, (frame + 2) % 4), (False, frame)):
        color = shadow if far else coat
        for joint, bend, hoof in [(hip, *strides[step][0]),
                                  (shoulder, *strides[step][1])]:
            y = 20
            foot = y + length - (2 if step == 3 else 0)
            canvas.polygon(color, f"{joint-2},{y-1} {joint+2},{y} "
                           f"{joint+bend+1},{y+3} {joint+hoof+1},{foot-1} "
                           f"{joint+hoof+3},{foot} {joint+hoof-1},{foot} "
                           f"{joint+bend-2},{y+4}")
            canvas.pixel(joint + hoof + 1, foot, shadow)


def run_frame(species, frame):
    coat, light, dark, cream = COATS[species]
    y_offset = (0, 1, 0, -1)[frame]
    if species == "stag":
        y_offset -= 2
    c = Canvas((48, 32), (0, y_offset))
    p = c.polygon

    # Tail, planted behind the torso. A squirrel carries its plume upwards.
    if species in {"fox", "wolf"}:
        lift = (0, 1, 2, 1)[frame]
        p(coat, f"2,{10+lift} 6,{13+lift} 10,{13+lift} 16,17 17,20 13,21 7,18 3,14")
        p(cream if species == "fox" else dark,
          f"2,{10+lift} 6,{13+lift} 8,{13+lift} 7,{16+lift} 5,{15+lift}")
    elif species == "squirrel":
        p(coat, "17,20 10,20 6,17 4,13 4,7 6,4 11,3 15,5 16,8 14,12 11,12 12,9 10,8 9,10 10,14 15,15")
        p(light, "5,11 5,7 7,5 12,4 14,6 10,6 7,9")
        p(dark, "7,14 11,17 16,16 17,19 11,19 8,17")
    elif species in {"badger", "stag", "hare", "boar"}:
        p(cream if species in {"hare","stag"} else dark, "17,17 11,15 11,13 13,12 18,15")

    draw_legs(c, species, frame, coat, light, dark)
    if species == "hedgehog":
        p(dark, "8,20 9,17 8,16 11,15 10,13 14,12 14,10 17,11 18,8 20,10 24,8 27,10 30,9 32,12 35,13 36,20 33,22 13,23")
        for x,y in [(12,16),(16,13),(15,19),(20,12),(21,16),(25,11),(25,19),(27,14),(31,16)]:
            p(light, f"{x},{y+2} {x+2},{y} {x+1},{y+2}")
        p(cream,"28,20 31,15 34,13 36,15 38,18 43,20 41,21 34,22")
        p(coat, "31,17 31,14 33,13 34,15")
        c.pixel(37,17,INK)
        c.pixel(43,20,INK)
    else:
        p(coat, "13,18 14,15 17,13 22,12 28,14 32,13 34,15 33,19 29,22 24,22 21,21 17,22 14,21")
        p(light, "15,16 17,14 21,13 25,14 19,14")
        p(cream, "21,20 26,20 31,18 30,21 27,22 23,21")
        p(dark, "14,18 17,19 18,21 15,21")

        if species == "stag":
            p(coat, "28,19 30,13 32,9 32,6 35,5 38,7 43,8 42,11 36,11 32,20")
            p(cream, "32,17 34,11 37,10 40,10 35,13")
            p(light, "33,7 29,6 27,4 31,4 34,5")
            p("#7c5943","34,5 29,4 25,2 24,0 26,0 27,2 30,3 28,0 30,0 32,3 34,3")
            c.pixel(37,8,INK)
            c.pixel(43,8,INK)
            for x,y in [(22,15),(19,16),(24,16)]:
                c.pixel(x,y,cream)
        else:
            # The badger's compact wedge, hare's rounder face and fox's long
            # muzzle each remain recognisable while sharing the same rig.
            p(coat, "29,17 30,13 33,10 37,10 39,12 40,14 44,15 42,17 37,18 32,20")
            if species == "hare":
                p(coat, "32,13 29,9 25,4 25,2 27,2 31,5 35,11")
                p(cream,"32,10 28,5 27,4 27,5")
                p(light,"34,11 33,7 30,2 30,1 32,1 36,7 36,11")
                p("#bb7b72","34,8 32,4 32,3 35,7")
            elif species in {"fox", "wolf", "squirrel"}:
                p(dark, "34,12 36,5 38,6 38,12")
                p(coat,"30,13 29,6 30,5 35,10 35,13")
                p(dark,"31,11 31,8 33,10")
                p(light,"33,12 36,11 38,12 35,12")
            else:
                p(dark,"30,14 29,11 30,9 33,9 35,12")
                p(light,"31,12 30,10 32,10 33,12")
            p(cream,"31,17 34,16 36,14 39,15 43,15 41,17 37,18 33,20")
            if species == "badger":
                p(cream,"31,12 33,10 36,10 39,13 43,15 40,15 35,13")
                p(INK,"31,16 32,13 35,12 38,13 40,15 37,14 34,14 33,16")
            if species == "boar":
                p(dark,"17,13 17,11 20,12 20,10 23,12 24,11 28,13")
                p("#cd8c81","40,14 43,13 44,14 44,16 41,16")
                p(EYE_LIGHT,"38,16 40,16 41,13 41,16 39,18")
            else:
                c.pixel(43,15,INK)
            c.pixel(37,13,INK)
            if species not in {"boar", "badger"}:
                c.pixel(36,12,cream)
    return c.outlined()


def portrait(species):
    """A bust, drawn separately from the tiny side-view animation."""
    coat, light, dark, cream = COATS[species]
    c = Canvas((48,48))
    p = c.polygon

    if species == "hedgehog":
        p(dark,"6,41 7,37 4,34 7,32 5,29 8,28 6,25 10,24 8,20 12,20 11,15 15,16 16,11 19,13 22,8 25,12 28,9 29,13 33,13 34,16 36,17 33,29 29,38 31,44 19,46 10,45")
        for x,y in [(7,31),(10,26),(13,20),(16,16),(20,14),(24,13),(11,33),(15,28),(18,22),(22,18),(28,16),(15,38),(19,33),(23,27),(25,22),(12,42)]:
            p(coat,f"{x},{y+4} {x+3},{y} {x+2},{y+3}")
            c.pixel(x+2,y+1,light)
        p(cream,"17,42 21,34 24,27 26,22 30,19 35,19 38,22 40,27 45,30 44,32 40,33 34,32 30,36 30,42 33,44 23,45")
        p(light,"20,41 25,34 25,29 27,26 29,26 30,29 29,33 26,35 25,41")
        p(coat,"22,28 22,23 24,20 27,20 29,23 28,26 26,28")
        p(dark,"24,26 24,23 26,22 27,23 26,25")
        p(INK,"33,24 35,23 37,25 36,27 34,27 33,26")
        c.pixel(34,24,EYE_LIGHT)
        p(INK,"42,28 45,29 45,31 43,31 42,30")
        return c.outlined()

    # Chest ruff and near shoulder; the shape tucks under the diagonal jaw.
    p(dark,"7,44 10,36 14,31 17,22 26,19 34,24 30,32 31,34 27,34 27,37 25,36 29,43 26,45 15,46")
    p(coat,"8,43 11,38 12,33 15,33 15,28 20,24 28,25 26,33 23,36 26,42 24,45 14,45")
    p(cream,"16,28 23,25 32,28 30,33 28,34 28,36 26,35 25,39 24,37 22,42 21,38 19,40 20,35 16,36 17,32 14,33")
    p(light,"9,42 13,37 16,36 14,39 12,41")

    if species == "hare":
        p(dark,"27,20 27,12 28,7 28,2 30,2 32,6 31,13 30,20")
        p(coat,"19,23 17,15 13,9 13,3 15,1 18,2 21,8 23,14 26,20")
        p("#cd9184","19,17 16,10 15,4 16,3 18,6 20,11 21,16")
        p(light,"21,17 21,12 18,5 17,3 18,4 22,10 23,16")
    elif species == "stag":
        p("#8d6653","24,18 21,12 16,11 10,8 7,4 7,2 9,3 11,6 15,8 13,3 13,1 15,2 17,7 19,9 21,9 20,6 21,3 22,4 23,9 26,13 28,17")
        p("#ddbd87","23,14 20,11 16,10 12,8 9,5 13,8 18,9 22,10")
        p(dark,"28,18 30,11 29,6 30,3 31,4 32,9 35,6 36,3 37,4 36,8 33,12 32,17")
        p(coat,"21,22 14,20 11,16 12,15 17,16 23,20")
        p(cream,"20,20 15,19 13,16 17,18")
    elif species in {"fox","wolf","squirrel"}:
        p(dark,"29,21 31,13 35,7 36,8 35,16 34,22")
        top = 3 if species=="squirrel" else 6
        p(coat,f"16,22 14,13 14,{top} 16,{top+1} 22,11 25,19")
        p(light,f"16,16 15,10 15,{top+1} 18,{top+3} 23,15 21,15")
        p(dark,"17,18 16,11 18,12 22,17 22,19")
    else:
        p(dark,"28,21 30,16 33,15 35,17 34,21")
        p(coat,"15,23 12,20 12,15 15,13 18,14 23,19 22,23")
        p(light,"14,19 14,16 16,15 19,17 17,16")
        p(dark,"16,21 15,18 17,17 20,19 20,21")

    p(coat,"13,30 15,26 14,27 17,22 20,20 21,18 26,17 29,17 33,18 36,21 37,24 40,26 44,27 44,30 40,32 35,32 32,34 28,35 22,32 19,32 16,34 17,31")
    p(light,"18,25 21,21 26,19 30,18 33,20 33,21 30,20 26,21 28,21 25,23 21,24")
    p(cream,"16,29 21,27 25,28 30,26 34,25 38,26 41,28 45,28 44,30 40,31 37,31 33,33 28,34 24,32 22,30 18,32 20,29")
    p(dark,"28,34 32,32 36,31 39,31 36,32 32,33")
    if species == "badger":
        p(cream,"18,23 23,19 28,18 31,18 34,20 37,24 41,26 42,28 39,28 33,24 27,22 22,22")
        p(INK,"13,29 17,25 21,23 27,22 31,22 35,24 40,27 41,28 36,27 32,25 26,26 24,28 20,29 17,28")
    elif species == "boar":
        p(dark,"15,24 16,19 18,20 18,16 20,17 21,14 23,16 25,14 28,16 31,16 33,18 28,17 24,18 19,20")
        p("#d99381","39,26 41,24 45,25 46,27 45,30 41,30 39,29")
        p(dark,"44,26 45,26 44,28")
        p(EYE_LIGHT,"34,30 37,29 39,25 40,25 39,29 37,32 35,32")
    elif species == "stag":
        p(coat,"28,31 30,29 34,28 37,29 34,30")
        for x,y in [(14,39),(17,36),(12,41)]:
            c.pixel(x,y,cream)
    elif species == "wolf":
        p(dark,"22,26 25,23 30,22 32,22 32,23 28,23 25,25")
        p(coat,"16,31 21,28 19,31")
    # Little glints are drawn last, so the badger stripe cannot cover its eye.
    p(INK,"30,24 32,23 34,23 35,24 34,26 32,26 31,25")
    c.pixel(32,24,EYE_LIGHT)
    if species != "boar":
        p(INK,"41,26 44,26 45,27 44,29 42,29 40,27")
        c.pixel(43,26,dark)
    return c.outlined()


def main():
    DESTINATION.mkdir(parents=True,exist_ok=True)
    for species in COATS:
        strip = Image.new("RGBA",(192,32))
        for frame in range(4):
            strip.alpha_composite(run_frame(species,frame), (48*frame,0))
        strip.save(DESTINATION / f"{species}_run.png")
        portrait(species).save(DESTINATION / f"{species}_portrait.png")


if __name__ == "__main__":
    main()

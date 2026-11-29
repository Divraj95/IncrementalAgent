"""Prepare pixel-art controls for Clover Downs (Python 3 and Pillow).

With no arguments, regenerate the original frames, editor resources and marks.
Pass a licensed Minifantasy UI Overhaul v1.0 ZIP to also build two local skin
masks. Godot includes those masks in the playable build, and Git ignores them.
"""
import argparse
from io import BytesIO
from pathlib import Path
from zipfile import ZipFile

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
UI = ROOT / "art/ui"
LOCAL = ROOT / "art/minifantasy/ui"
# The style script uses these six intensity bands to apply game palette colors.
OUTLINE, DEEP, SHADE, FACE, LIGHT, GLINT = (16, 48, 80, 128, 176, 224)


def stepped(draw, inset, tone):
    a = inset
    b = 23 - inset
    draw.polygon([(a+2,a),(b-2,a),(b,a+2),(b,b-2),(b-2,b),(a+2,b),
                  (a,b-2),(a,a+2)], fill=(tone,tone,tone,255))


def fallback(kind):
    image = Image.new("RGBA", (24,24))
    draw = ImageDraw.Draw(image)
    for inset,tone in enumerate([OUTLINE, LIGHT, SHADE, FACE]):
        stepped(draw, inset, tone)
    for x in (3,19):
        draw.point((x,3),fill=(GLINT,GLINT,GLINT))
    if kind == "button":
        draw.line((3,21,20,21),fill=(DEEP,DEEP,DEEP))
    return image


def prepare_local(archive: Path, output: Path = LOCAL):
    source_name = "_Minifantasy_UI_Overhaul_Assets/Classic_Minifantasy_UI/_Classic_UI.png"
    with ZipFile(archive) as pack:
        matches = [name for name in pack.namelist() if name.endswith("/" + source_name)]
        if len(matches) != 1:
            raise ValueError("Expected one Classic UI sheet in the UI Overhaul v1.0 archive.")
        sheet = Image.open(BytesIO(pack.read(matches[0]))).convert("RGBA")
    # Both square samples have doubled source pixels. Keep their native
    # stepped corner geometry while reducing the patch from 48px to 24px.
    patches = {
        "panel": ((64,48,112,96), {
            "000000":OUTLINE, "380026":DEEP, "5b001c":DEEP, "9f0000":SHADE,
            "d25f3d":GLINT, "77431d":SHADE, "a87941":LIGHT, "cf9b5d":LIGHT,
            "e7bc78":FACE,
        }),
        "button": ((64,384,112,432), {
            "000000":OUTLINE, "77431d":DEEP, "a87941":SHADE, "cf9b5d":FACE,
            "e7bc78":LIGHT, "cd9858":GLINT,
        }),
    }
    output.mkdir(parents=True, exist_ok=True)
    for name, (rect, palette) in patches.items():
        patch = sheet.crop(rect).resize((24,24), Image.Resampling.NEAREST)
        for y in range(patch.height):
            for x in range(patch.width):
                r,g,b,a = patch.getpixel((x,y))
                if a:
                    tone = palette[f"{r:02x}{g:02x}{b:02x}"]
                    patch.putpixel((x,y),(tone,tone,tone,a))
        patch.save(output / f"{name}_mask.png")


def tint(mask, face, edge, focus):
    def color(hex_color):
        return tuple(bytes.fromhex(hex_color))
    def blend(a,b,t):
        return tuple(round(s*(1-t)+f*t) for s,f in zip(a,b))
    face, edge = color(face), color(edge)
    palette = {
        OUTLINE:edge, DEEP:blend(edge,(0,0,0),0.2), SHADE:blend(face,edge,0.62),
        FACE:face, LIGHT:blend(face,(255,255,255),0.12),
        GLINT:blend(edge,(255,240,184),0.65),
    }
    image = mask.copy()
    for y in range(image.height):
        for x in range(image.width):
            r,_,_,a = mask.getpixel((x,y))
            if a:
                alpha = 0 if focus and r == FACE else a
                image.putpixel((x,y),(*palette[r],alpha))
    return image


def editor_styles():
    styles = {
        "panel": ("panel","1d312d","385049"),
        "button": ("button","253e36","53695f"),
        "primary": ("button","f29b78","925841"),
        "hover": ("button","385049","eac37d"),
        "pressed": ("button","1b3029","b39361"),
        "disabled": ("button","1b2d29","384b43"),
        "focus": ("panel","f2efdc","f2efdc"),
    }
    for name,(kind,face,edge) in styles.items():
        mask = fallback(kind)
        tint(mask, face, edge, name == "focus").save(UI / f"{name}.png")
        lines = ['[gd_resource type="StyleBoxTexture" format=3]', '',
                 f'[ext_resource type="Texture2D" path="res://art/ui/{name}.png" id="1"]',
                 '', '[resource]', 'texture = ExtResource("1")']
        for side in ["left","top","right","bottom"]:
            lines.append(f"texture_margin_{side} = 6.0")
            lines.append(f"content_margin_{side} = 0.0")
        if name == "focus":
            lines.append("draw_center = false")
        (UI/f"{name}.tres").write_text('\n'.join(lines)+'\n')


def marks():
    """Author these small white glyphs on a 16px grid, then tint in the UI."""
    directory = UI / "marks"
    directory.mkdir(exist_ok=True)
    for name in ["flag","stable","ledger","cup","coin","sound","mute","help",
                 "ticket","sun","clover","crest"]:
        unit = Image.new("RGBA",(16,16))
        d = ImageDraw.Draw(unit)
        white = "#ffffff"
        transparent = (0,0,0,0)
        def rect(points, fill=white):
            d.rectangle(points,fill=fill)
        def poly(points):
            d.polygon(points,fill=white)
        def line(points, width=1):
            d.line(points,fill=white,width=width)
        if name == "flag":
            rect((2,1,3,14)); rect((4,2,13,9))
            for x,y in [(4,2),(10,2),(7,5),(4,8),(10,8)]:
                rect((x,y,x+2,min(9,y+2)),transparent)
        elif name == "stable":
            poly([(0,7),(7,1),(8,1),(15,7),(13,8),(8,4),(3,8)])
            rect((3,8,12,14)); rect((5,9,10,13),transparent)
            line([(5,9),(10,14)],2)
        elif name == "ledger":
            rect((3,1,12,14)); rect((5,2,11,12),transparent)
            rect((4,13,13,14)); rect((6,4,10,4)); rect((6,7,9,7))
        elif name == "cup":
            poly([(3,2),(12,2),(11,7),(9,10),(6,10),(4,7)])
            line([(3,3),(1,3),(1,6),(4,8)]); line([(12,3),(14,3),(14,6),(11,8)])
            rect((7,10,8,12)); rect((5,13,10,13)); rect((4,14,11,14))
        elif name == "coin":
            d.ellipse((1,1,14,14),outline=white,width=2)
            poly([(8,4),(10,7),(8,11),(5,8)])
        elif name in {"sound","mute"}:
            rect((1,6,3,10)); poly([(3,6),(8,2),(8,13),(3,10)])
            if name=="mute":
                line([(10,5),(14,10)]); line([(14,5),(10,10)])
            else:
                line([(10,5),(12,7),(12,9),(10,11)])
                line([(12,2),(15,5),(15,11),(12,14)])
        elif name == "help":
            d.ellipse((0,0,15,15),outline=white)
            line([(5,5),(6,3),(9,3),(10,4),(10,6),(7,8),(7,9)],2); rect((7,11,8,12))
        elif name == "ticket":
            rect((1,3,14,12)); rect((1,7,2,8),transparent); rect((13,7,14,8),transparent)
            for y in (4,7,10):
                rect((10,y,10,y+1),transparent)
        elif name == "sun":
            d.ellipse((5,5,10,10),fill=white)
            for points in [(7,1,7,3),(7,12,7,14),(1,7,3,7),(12,7,14,7),
                           (2,2,4,4),(11,11,13,13),(2,13,4,11),(11,4,13,2)]:
                line(points)
        else:
            for bounds in [(2,5,7,9),(5,1,9,6),(9,4,13,9)]:
                d.ellipse(bounds,fill=white)
            poly([(7,7),(10,7),(8,11),(6,13),(4,13),(7,10)])
            if name=="crest":
                badge=Image.new("RGBA",(32,32))
                b=ImageDraw.Draw(badge)
                b.polygon([(3,2),(9,4),(15,1),(21,4),(28,2),(28,16),(25,21),(20,26),(15,30),(9,26),(5,21),(3,16)],outline=white,width=2)
                badge.alpha_composite(unit,(8,7))
                unit=badge
        unit.save(directory/f"{name}.png")
        if name=="crest":
            canvas=Image.new("RGBA",unit.size,"#182e24")
            glaze=Image.new("RGBA",unit.size,"#ebc786")
            canvas.paste(glaze,(0,0),unit.getchannel("A"))
            canvas.resize((128,128),Image.Resampling.NEAREST).save(ROOT/"art/club_mark.png")


if __name__ == "__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("zip",nargs="?",type=Path)
    options=parser.parse_args()
    UI.mkdir(parents=True,exist_ok=True)
    for kind in ("button","panel"):
        fallback(kind).save(UI/f"{kind}_mask.png")
    editor_styles()
    marks()
    if options.zip:
        prepare_local(options.zip)

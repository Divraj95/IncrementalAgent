"""Paint the four woodland race backdrops at their native pixel resolution.

Run with Python 3 and Pillow. Each course has a fixed seed so rerunning the
illustrator produces identical PNGs; the game only loads the finished art.
"""
from math import sin
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

WIDTH, HEIGHT = 512, 204
OUTPUT = Path(__file__).resolve().parents[1] / "art" / "track"
COURSES = ("clover", "bramble", "saltwind", "lantern")

# Front to back, cool distant values separate the skyline from the racetrack.
PALETTES = [
    dict(sky=["79b7bd", "a3cbd0", "ccddc6"], cloud=["e8e6ca", "fff1cd"],
         hills=["8db4aa", "789c95", "597e78"], leaf=["264e48", "386957", "58875b", "86a565"],
         grass=["40654b", "668951", "9eaf64", "c5c575"], turf=["ad8155", "c49864", "d7ae78", "e3c590"]),
    dict(sky=["8caeac", "b8c8b2", "d8d9b6"], cloud=["d9dcbe", "f3e9c5"],
         hills=["92aa93", "768e79", "536e63"], leaf=["203f3a", "345c49", "587951", "88a461"],
         grass=["3e6448", "68864c", "97a45b", "c2bb71"], turf=["9f7055", "b68962", "caa274", "daba88"]),
    dict(sky=["6caebd", "8fc6d1", "c1dcda"], cloud=["e4e7d5", "fff2d7"],
         hills=["8eacac", "718e91", "546f73"], leaf=["375953", "48766c", "719875", "a6b880"],
         grass=["68794e", "98a063", "bdba78", "dbcb90"], turf=["b2996c", "ccaf7e", "dec494", "edd6a5"]),
    dict(sky=["555075", "938099", "d1a39c"], cloud=["bc9ba6", "e9bcad"],
         hills=["988a9d", "777992", "555e79"], leaf=["313d51", "414e5d", "5b6771", "85918b"],
         grass=["515959", "727562", "999274", "bab181"], turf=["92765e", "ac8d70", "c8ac88", "dbc09e"]),
]


class Course:
    def __init__(self, index):
        self.index = index
        self.rng = Random(7847 + index * 71)
        self.p = PALETTES[index]
        self.img = Image.new("RGB", (WIDTH, HEIGHT))
        self.draw = ImageDraw.Draw(self.img)

    def box(self, x, y, w, h, col):
        if w > 0 and h > 0:
            self.draw.rectangle((x, y, x + w - 1, y + h - 1), fill="#" + col)

    def poly(self, points, col):
        self.draw.polygon(points, fill="#" + col)

    def line(self, points, col, weight=1):
        self.draw.line(points, fill="#" + col, width=weight)

    def oval(self, box, col):
        self.draw.ellipse(box, fill="#" + col)

    def cloud(self, x, y, width):
        """Flatten the base and light each lobe from the upper left."""
        shadow, light = self.p["cloud"]
        # Unite the silhouette first so individual lobes have shared shadows.
        lobes = []
        for i in range(9):
            height = int((0.4 + 0.65 * sin(i / 8 * 3.14)) * width / 5)
            cx = x + i * width // 10
            r = self.rng.randint(5, 11)
            lobes.append((cx-r,y-height,cx+r,y+2))
        for left,top,right,base in lobes:
            self.oval((left,top,right,base),shadow)
        for left,top,right,base in lobes:
            self.oval((left,top,right-1,base-4),light)
        self.box(x-7,y-2,width-5,3,light)
        self.box(x+5,y+2,width-15,1,shadow)
        self.box(x+width-6,y+3,9,1,light)

    def sky(self):
        top, middle, bottom = self.p["sky"]
        # Low-contrast stepped bands suit a small-resolution landscape.
        for y in range(75):
            a, b = (top, middle) if y < 32 else (middle, bottom)
            t = (y // 4 * 4 / 32) if y < 32 else ((y - 32) // 4 * 4 / 43)
            color = "".join(f"{round(int(a[i:i+2],16)*(1-t)+int(b[i:i+2],16)*t):02x}" for i in (0, 2, 4))
            self.box(0, y, WIDTH, 1, color)
        if self.index == 3:
            self.oval((315, 8, 335, 28), "e8c59e")
            self.oval((315, 8, 333, 26), "f8d4a9")
            for _ in range(58):
                self.box(self.rng.randrange(WIDTH), self.rng.randrange(26), 1, 1, "dac1c2")
        for x, y, w in [(-26, 10, 68), (73, 25, 38), (150, 12, 95), (248, 25, 42), (360, 19, 72), (468, 8, 55)]:
            self.cloud(x + self.index * 13 % 19, y, w)
        for x, y in [(91, 12), (96, 10), (337, 21), (344, 16)]:
            self.line([(x-2,y-1), (x,y), (x+2,y-2)], self.p["hills"][0])

    def ridge(self, horizon, amplitude, step, shade, phase):
        points = [(-10, HEIGHT)]
        for x in range(-10, WIDTH + step, step):
            y = horizon + amplitude * (sin(x / 56 + phase) + .52 * sin(x / 21 - phase))
            points.append((x, int(y) + self.rng.randint(-2, 2)))
        self.poly(points + [(WIDTH + step, HEIGHT)], shade)

    def mountains(self):
        for i, col in enumerate(self.p["hills"]):
            amplitude = (8 - i) if self.index != 3 else 18 - i * 3
            self.ridge(36 + 10 * i, amplitude, 14, col, .9 * i + self.index)
        if self.index == 3:
            for x, y in [(47,28),(192,17),(227,25),(444,35)]:
                self.poly([(x-28,y+24),(x,y),(x+29,y+26)], "788197")
                self.poly([(x,y),(x+29,y+26),(x+6,y+19)], "676e88")
                self.poly([(x-9,y+8),(x,y),(x+9,y+8),(x+1,y+5),(x-3,y+7),(x-3,y+5)], "c4b6bc")

    def tower(self, x, base, h, w, roof="7d6662"):
        y = base - h
        self.box(x+1, y-3, w, h+4, "757969")
        self.box(x, y, w-3, h, "b9af8e")
        self.box(x+1, y+1, 2, h-1, "d2c29c")
        self.poly([(x-3,y),(x+w//2,y-w),(x+w+2,y)], roof)
        self.poly([(x-3,y),(x+w//2,y-w),(x+w//2-1,y)], "aa8c75")
        for level in range(y+3, base, 7):
            self.box(x+w//2-1,level,2,3,"656f69")
        self.box(x+w//2,y-w-6,1,6,"807962")
        self.poly([(x+w//2+1,y-w-6),(x+w//2+8,y-w-5),(x+w//2+1,y-w-3)],"c38764")

    def castle(self):
        x, base = 283, 57
        self.box(x-18,base-14,34,15,"b4ac8f")
        self.poly([(x-21,base-14),(x-12,base-22),(x+14,base-22),(x+21,base-14)],"948172")
        for dx in range(-12, 17, 7):
            self.box(x+dx,base-12,2,4,"718073")
        for dx,h,w in [(-23,16,7),(-10,22,9),(14,19,8)]:
            self.tower(x+dx,base,h,w)
        self.tower(x+2,base,29,9)

    def water(self):
        sea = self.index == 2
        top = 46 if sea else 60
        colors = ["7baab1", "8fbfc0", "bad9cf"] if sea else ["79a099","8bb1a4","bad1b9"]
        self.box(0,top,WIDTH,29,colors[0])
        self.box(0,top+2,WIDTH,10,colors[1])
        for _ in range(130):
            self.box(self.rng.randrange(WIDTH),self.rng.randrange(top+2,top+27),self.rng.randrange(2,16),1,self.rng.choice(colors))
        if sea:
            for x,y,s in [(145,62,11),(284,54,7),(370,63,9)]:
                self.line([(x,y-s-1),(x,y)],"766f63")
                self.poly([(x-1,y-s),(x-1,y-2),(x-s+1,y-2)],"f5e6c6")
                self.poly([(x+1,y-s+2),(x+1,y-2),(x+s-2,y-2)],"cf957d")
                self.poly([(x-s,y),(x+s,y),(x+s-4,y+2),(x-s+3,y+2)],"767c73")
            self.poly([(18,66),(26,59),(58,58),(66,65)],"6b877d")
            self.tower(42,59,22,7,roof="a55f50")
            self.box(42,43,7,4,"a9705e")

    def pine(self, x, y, h, far=False):
        dark, mid, lit, _ = self.p["leaf"]
        if far:
            dark, mid, lit = self.p["hills"][2], self.p["leaf"][1], self.p["leaf"][2]
        self.box(x-1,y-h//4,3,h//4,"655e4d")
        for section in [0.76, 0.52, 0.29]:
            tip = y-h + int(h*(.76-section)*1.75)
            spread = int(h*(.95-section)*.46) + 2
            floor = min(y-3,tip+int(h*.48))
            self.poly([(x,tip),(x+spread,floor-1),(x+2,floor),(x-1,floor-1),(x-spread,floor+1)],dark)
            self.poly([(x,tip),(x+1,tip+6),(x-2,floor-3),(x-spread+2,floor-1)],mid)
            if h > 22:
                self.line([(x-2,tip+6),(x-spread+2,floor-2)],lit)

    def oak(self, x, y, h):
        dark, mid, lit, bright = self.p["leaf"]
        r = int(h*.30)
        self.box(x-2,y-h//2,5,h//2,"514c41")
        self.box(x-2,y-h//2,2,h//2,"807357")
        self.line([(x,y-3),(x+2,y-h//4),(x+r-2,y-h//2)],"675f4c",2)
        cy = y-int(h*.59)
        clusters = []
        for dx,dy,scale in [(0,0,.95),(-.76,.03,.57),(.67,-.04,.63),(.29,-.58,.7),(-.49,-.59,.58),(-.47,.45,.47),(.50,.40,.55)]:
            rad = int(r*scale)
            xx,yy = x+int(r*dx),cy+int(r*dy)
            clusters.append((xx,yy,rad))
            self.oval((xx-rad,yy-rad,xx+rad,yy+rad),dark)
        for xx,yy,rad in clusters:
            self.oval((xx-rad,yy-rad,xx+rad-1,yy+rad-4),mid)
        for xx,yy,rad in clusters:
            # Broad broken patches of foliage read as a canopy at native size.
            for _ in range(rad*4):
                dx,dy = self.rng.randint(-rad,rad), self.rng.randint(-rad,rad)
                if dx*dx + dy*dy < (rad-1)**2 and dx+dy < rad//3:
                    color = bright if dx+dy < -rad//2 and self.rng.randrange(4)==0 else lit
                    self.box(xx+dx,yy+dy,self.rng.choice([1,2,3]),1,color)

    def landscape(self):
        if self.index in (0,2):
            self.water()
        if self.index == 0:
            self.poly([(230,63),(246,60),(259,55),(286,54),(304,55),(319,60),(341,63)],"738b79")
            self.line([(236,62),(253,59),(262,56),(282,55),(302,56),(307,58)],"a3ac80")
            self.castle()
        grass = self.p["grass"]
        self.ridge(74,6,16,grass[2],1.3)
        self.ridge(81,4,15,grass[1],3.1)
        for _ in range(180):
            x,y = self.rng.randrange(WIDTH), self.rng.randrange(78,91)
            self.box(x,y,self.rng.randrange(1,4),1,self.rng.choice(grass[1:]))
        if self.index == 1:
            self.tower(246,69,27,12)
            self.tower(261,71,18,10)
        if self.index == 3:
            self.tower(289,68,23,10,roof="68617c")
        for x in range(-7,WIDTH+5,3):
            if self.index == 2 and 78 < x < 402:
                continue
            h = int(9 + 7*sin(x/42) + self.rng.randrange(8))
            if self.index == 1 or self.index == 3:
                h += 10
            self.pine(x,79+int(4*sin(x/54)),h,far=True)
        for x in [-12, 6, 27, 44, 463, 484, 508, 526]:
            h = self.rng.randint(35,60)
            if self.index in (0,1) and x%2==0:
                self.oak(x,85,h)
            else:
                self.pine(x,86,h)

    def crowd(self, x, y, width, count):
        for _ in range(count):
            xx = x + self.rng.randrange(width)
            yy = y + self.rng.randrange(3)
            jacket = self.rng.choice(["547b75","9a665d","d7b374","96a19d","898398","759063"])
            self.box(xx,yy+2,4,3,"505c53")
            self.box(xx,yy+2,3,2,jacket)
            self.box(xx+1,yy,2,2,self.rng.choice(["d5b696","a58870","dcbaa1"]))
            self.box(xx+1,yy-1,2,1,self.rng.choice(["736a54","6a574a","a28e65"]))

    def stand(self, x, y, width, color):
        """A timber spectator shelter with a striped canvas awning."""
        self.box(x+2,y+2,width-2,12,"71684f")
        self.box(x+4,y+3,width-6,9,"536357")
        for level in (4,8):
            self.box(x+4,y+level+3,width-6,1,"9c8a65")
            self.crowd(x+5,y+level-1,width-11,width//7)
        for post in [3,width//2,width-4]:
            self.box(x+post,y-1,2,16,"827354")
            self.box(x+post,y,1,15,"bdab7c")
        roof = [(x-2,y),(x+8,y-9),(x+width-10,y-9),(x+width+2,y)]
        self.poly(roof,color)
        for offset in range(9,width-12,10):
            self.poly([(x+offset,y-9),(x+offset+4,y-9),(x+offset+2,y),(x+offset-4,y)],"dbcba3")
        self.box(x-2,y,width+5,2,color)
        for offset in range(0,width,10):
            self.box(x+offset,y,4,3,"e7d9b1")
        self.box(x+8,y-10,width-16,1,"ddc799")

    def pennants(self, a, b, y, sag=7):
        xs = range(a,b+1)
        def wire(x):
            t = (x-a)/(b-a)
            return int(y+sag*4*t*(1-t))
        self.line([(x,wire(x)) for x in xs],"7b7459")
        for i,x in enumerate(range(a+5,b-3,10)):
            col = ["d98a68","ddd093","7fa89b","b17b7b"][i%4]
            top = wire(x)
            self.poly([(x,top),(x+5,top+1),(x+2,top+7)],col)
            self.line([(x,top),(x+1,top+3)],"edd9a9")
        for x in (a,b):
            self.box(x,y-2,2,90-y,"72674c")
            self.box(x-1,y-3,3,2,"c8ae7d")

    def far_rail(self):
        self.stand(56,71,58,"a36858")
        self.stand(390,70,54,"6f8d84")
        self.crowd(139,81,188,39)
        self.pennants(123,195,66)
        self.pennants(329,383,66)
        g = self.p["grass"]
        self.box(0,88,WIDTH,13,g[1])
        for _ in range(75):
            x,y=self.rng.randrange(WIDTH),self.rng.randrange(91,97)
            self.box(x,y,self.rng.randrange(2,8),1,g[2])
        for y in [87,92]:
            self.box(0,y,WIDTH,2,"8e8066")
            self.box(0,y,WIDTH,1,"ddcfa6")
        for x in range(3,WIDTH,17):
            self.box(x,85,3,11,"756c54")
            self.box(x,85,2,9,"c5b793")
            self.box(x,84,2,1,"e5d5ac")
        self.box(0,98,WIDTH,1,g[3])

    def track(self):
        dark, mid, light, cream = self.p["turf"]
        self.box(0,99,WIDTH,77,mid)
        for lane in range(3):
            y = 99+lane*25
            self.box(0,y,WIDTH,2,dark)
            self.box(0,y+3,WIDTH,15,light)
            self.box(0,y+18,WIDTH,4,mid)
            for _ in range(210):
                x = self.rng.randrange(WIDTH); h = self.rng.randrange(2,24)
                color = self.rng.choice([light,mid,light,cream] if h < 18 else [light,mid,dark])
                self.box(x,y+h,self.rng.randrange(1,7),1,color)
            if lane > 0:
                for x in range(0,WIDTH,17):
                    self.box(x,y+1,9,1,cream)
        self.box(48,99,2,75,cream)
        for x in range(2):
            for y in range(15):
                shade = "eadbb0" if (x+y)%2 else "756f58"
                self.box(456+x*5,99+y*5,5,5,shade)
        for x in (48,465):
            self.box(x-1,81,3,17,"71624d")
            self.box(x-1,82,1,17,"e9cd98")
            self.poly([(x+1,81),(x+13,82),(x+8,85),(x+13,87),(x+1,87)],"b86c58" if x==48 else "d0ad60")
            self.box(x-1,79,3,2,"eadbb0")

    def foreground(self):
        g = self.p["grass"]
        self.box(0,174,WIDTH,30,g[1])
        self.box(0,174,WIDTH,2,g[0])
        self.box(0,176,WIDTH,2,g[3])
        for _ in range(490):
            x,y = self.rng.randrange(WIDTH), self.rng.randrange(177,HEIGHT)
            self.box(x,y,self.rng.choice([1,2,3,5]),1,self.rng.choice(g))
        # Broken horizontal shadows keep the rail grounded in the grass.
        for x in range(4,WIDTH,31):
            self.poly([(x,189),(x+4,190),(x+12,195),(x+7,195)],g[0])
        for y in [180,186]:
            self.box(0,y+1,WIDTH,3,"71644d")
            self.box(0,y,WIDTH,2,"bdab83")
            self.box(0,y,WIDTH,1,"dfce9e")
        for x in range(4,WIDTH,31):
            self.box(x,178,5,14,"675d49")
            self.box(x,178,3,13,"b6a27b")
            self.box(x-1,177,6,2,"dcca9d")
            self.box(x+1,181,1,1,"877353")
        for center in [-3,37,125,202,309,387,471,506]:
            for _ in range(15):
                x,y = center+self.rng.randrange(-13,14),self.rng.randrange(194,206)
                self.line([(x,y),(x+1,y-4)],g[0])
                self.line([(x,y-1),(x-3,y-4)],g[2])
                if self.rng.randrange(2):
                    flower = self.rng.choice(["d9bc67","eadbb4","d29b8a"])
                    self.box(x,y-5,2,2,flower)
                    self.box(x+1,y-6,1,2,"ede4c3")
        # Tall grasses at the near lens give a separate foreground plane.
        for center in (1,17,154,348,492,509):
            for _ in range(8):
                x = center + self.rng.randint(-7,7)
                tip = self.rng.randrange(189,201)
                side = self.rng.choice([-1,1])
                self.poly([(x,204),(x+side,tip+4),(x+side*5,tip),(x+side*3,tip+8),(x+2,204)],g[0])
                self.line([(x+side*4,tip+1),(x+side,tip+6)],g[2])
        if self.index == 3:
            for x in (28,115,204,315,410,490):
                self.box(x,72,2,14,"514e4e")
                self.box(x-2,73,5,7,"9e7764")
                self.box(x-1,74,3,4,"f3c883")
                self.box(x-3,72,7,1,"555157")

    def paint(self):
        self.sky()
        self.mountains()
        self.landscape()
        self.far_rail()
        self.track()
        self.foreground()
        return self.img


if __name__ == "__main__":
    OUTPUT.mkdir(exist_ok=True, parents=True)
    for index, name in enumerate(COURSES):
        Course(index).paint().save(OUTPUT / f"{name}.png", optimize=True)

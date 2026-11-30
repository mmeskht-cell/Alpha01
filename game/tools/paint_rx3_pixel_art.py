"""Editable RX3 pixel artwork. Run with Pillow to regenerate the transparent PNG layers."""
from hashlib import sha256
from pathlib import Path
import json

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1] / "assets/art/rx3"
COLORS = {
    "ink": "#171c20", "deep": "#242b2d", "coal": "#343b3a",
    "wall": "#4c5048", "wall_light": "#636458", "wall_edge": "#777363",
    "sky": "#8b9d9f", "mist": "#71878e", "water": "#536b74",
    "steel": "#546369", "steel_lit": "#8e9e9c", "frost": "#b2c1b8",
    "beam": "#372f2a", "oak": "#594737", "grain": "#705842",
    "oak_lit": "#8f6d4b", "amber": "#ba8a56", "lamp": "#e3bd7f",
    "linen": "#d4c5a2", "paper": "#b09b77", "red": "#8b554e",
    "red_lit": "#b67462", "olive": "#656b51", "olive_lit": "#91906a",
    "canvas": "#767360", "teal": "#547470", "blue": "#587381",
    "skin_dark": "#765143", "skin": "#b18063", "skin_lit": "#d2a884",
}
assets = {}


class Plate:
    def __init__(self, width, height, fill=None):
        self.image = Image.new("RGBA", (width, height), COLORS.get(fill, fill) if fill else (0, 0, 0, 0))
        self.draw = ImageDraw.Draw(self.image)

    def box(self, x, y, w, h, color):
        self.draw.rectangle((x, y, x + w - 1, y + h - 1), fill=COLORS.get(color, color))

    def shape(self, points, color):
        self.draw.polygon(points, fill=COLORS.get(color, color))

    def stroke(self, points, color, width=1):
        self.draw.line(points, fill=COLORS.get(color, color), width=width)

    def save(self, key, role, pivot=(0.5, 0.5)):
        file = ROOT / (key + ".png")
        file.parent.mkdir(parents=True, exist_ok=True)
        self.image.save(file, optimize=True)
        assets[key] = {
            "path": str(file.relative_to(ROOT)),
            "sha256": sha256(file.read_bytes()).hexdigest(),
            "size": list(self.image.size),
            "pivot": list(pivot),
            "role": role,
        }


def harbor():
    p = Plate(640, 360, "sky")
    for y, h, c in [(14, 26, "#98a7a5"), (60, 15, "mist"), (107, 30, "#9daaa4"),
                    (172, 30, "mist"), (235, 125, "water")]:
        p.box(0, y, 640, h, c)
    for x, top, width in [(10, 172, 58), (53, 158, 83), (185, 193, 71),
                          (278, 175, 113), (402, 160, 60), (535, 187, 105)]:
        p.shape([(x, 239), (x, top + 9), (x + 13, top), (x + width - 5, top),
                 (x + width, top + 12), (x + width, 241)], "steel")
        p.box(x + 9, top + 15, width - 17, 5, "mist")
    for x, y, length in [(108, 109, 87), (379, 118, 72), (505, 102, 111)]:
        p.stroke([(x, 233), (x + 10, y), (x + length, y), (x + length, y + 55)], "coal", 3)
        p.stroke([(x - 3, y + 31), (x + 10, y), (x + 32, y + 25), (x + 99, y + 2)], "steel", 2)
        p.box(x - 10, 222, 29, 14, "deep")
    for x, y, w in [(30, 263, 92), (147, 248, 110), (335, 256, 52), (467, 279, 122),
                     (231, 287, 78), (51, 307, 178), (368, 334, 191), (532, 311, 94)]:
        p.box(x, y, w, 2, "mist")
    p.shape([(0, 300), (120, 294), (229, 298), (327, 319), (640, 335), (640, 359), (0, 359)], "deep")
    p.stroke([(0, 303), (123, 297), (229, 300), (325, 321), (639, 337)], "steel", 3)
    p.save("intro_port", "intro harbor")
    # The right-hand shop shell leaves the live menu on the darker quay.
    p.shape([(277, 94), (555, 58), (639, 91), (639, 359), (281, 359)], "coal")
    p.shape([(270, 89), (553, 52), (639, 84), (639, 95), (275, 106)], "ink")
    p.shape([(287, 114), (538, 86), (538, 340), (287, 360)], "wall")
    p.shape([(538, 86), (639, 118), (639, 359), (538, 340)], "deep")
    for x, y, w, h in [(325, 140, 108, 108), (448, 130, 73, 146), (552, 138, 53, 83)]:
        p.box(x - 4, y - 5, w + 8, h + 9, "ink")
        p.box(x, y, w, h, "oak_lit")
        p.shape([(x + 4, y + 4), (x + w - 5, y + 4), (x + w - 5, y + h - 9),
                 (x + 5, y + h - 4)], "amber")
        p.box(x + w // 2 - 2, y, 4, h, "beam")
        p.box(x, y + h // 2, w, 4, "beam")
    # Protection rails, masonry repairs and a dark transom on the harbor shop.
    p.stroke([(309, 131), (435, 116), (528, 108)], "steel", 2)
    p.stroke([(310, 326), (436, 309), (530, 301)], "wall_edge", 2)
    for x, y, w in [(294, 178, 19), (294, 191, 25), (303, 202, 17),
                    (294, 260, 58), (317, 269, 58), (301, 278, 42),
                    (591, 246, 39), (577, 254, 46), (602, 264, 25)]:
        p.box(x, y, w, 3, "coal" if x < 530 else "steel")
    p.box(443, 267, 83, 74, "beam")
    p.box(444, 269, 81, 4, "wall_edge")
    p.box(451, 276, 32, 55, "oak")
    p.box(487, 277, 33, 54, "oak")
    p.box(470, 299, 7, 3, "lamp")
    p.box(494, 299, 7, 3, "lamp")
    p.stroke([(458, 282), (458, 323), (478, 323)], "grain", 2)
    p.stroke([(514, 283), (514, 322), (493, 322)], "grain", 2)
    p.stroke([(324, 250), (433, 244), (433, 247)], "wall_edge", 3)
    p.box(319, 119, 106, 12, "deep")
    p.box(327, 122, 52, 2, "paper")
    p.shape([(321, 353), (461, 304), (510, 315), (550, 359)], "#766c56")
    p.stroke([(285, 344), (538, 328), (639, 347)], "wall_edge", 2)
    p.save("title_shop", "title")


def fittings(p):
    shelves = [
        (15, 51, 161, 148, [
            [(7, 37, 15, "crate", "oak"), (66, 27, 31, "bottle", "teal"), (99, 43, 23, "tin", "steel")],
            [(11, 34, 28, "file", "canvas"), (53, 31, 20, "crate", "olive"), (97, 50, 33, "crate", "oak")],
            [(17, 24, 18, "tin", "red"), (77, 63, 19, "file", "canvas")],
        ]),
        (464, 63, 154, 150, [
            [(11, 54, 31, "crate", "oak"), (75, 24, 24, "bottle", "olive"), (111, 28, 16, "tin", "steel")],
            [(12, 42, 18, "file", "canvas"), (61, 35, 30, "tin", "red"), (102, 32, 32, "crate", "oak")],
            [(7, 30, 26, "crate", "teal"), (41, 18, 20, "bottle", "olive"), (79, 53, 31, "file", "paper")],
        ]),
    ]
    for x, y, width, height, levels in shelves:
        p.box(x, y, width, height, "beam")
        p.box(x + 4, y + 5, width - 8, height - 10, "deep")
        p.box(x + 1, y + 3, width - 2, 3, "grain")
        for shelf, objects in enumerate(levels):
            yy = y + 46 + 45 * shelf
            p.box(x + 1, yy, width - 2, 5, "oak")
            p.box(x + 3, yy, width - 6, 2, "wall_edge")
            for dx, w, h, kind, color in objects:
                xx = x + dx
                top = yy - h
                if kind == "bottle":
                    p.shape([(xx, yy - 2), (xx, top + 10), (xx + 7, top + 7), (xx + 8, top),
                             (xx + w - 9, top), (xx + w - 8, top + 7), (xx + w - 1, top + 10),
                             (xx + w - 1, yy - 2)], color)
                    p.box(xx + 8, top, w - 16, 3, "steel")
                    p.box(xx + 4, top + h // 2, w - 8, 5, "paper")
                else:
                    p.box(xx, top, w, h, color)
                    p.box(xx + 2, top + 2, w - 4, 2, "wall_edge")
                    p.box(xx + w - 4, top + 4, 4, h - 4, "coal")
                    if kind == "file":
                        for spine in range(7, w - 3, 9):
                            p.box(xx + spine, top + 4, 2, h - 4, "deep")
                    elif kind == "crate":
                        p.box(xx + 5, yy - 6, w - 10, 3, "beam")
                        p.box(xx + w // 3, top + 8, w // 3, 5, "paper")
                    else:
                        p.box(xx + 2, yy - 3, w - 4, 2, "steel_lit")
        p.box(x - 2, y + 5, 3, height - 4, "coal")

def rooms():
    p = Plate(640, 360, "wall")
    p.box(0, 0, 640, 22, "deep")
    p.box(0, 22, 640, 5, "wall_edge")
    p.box(0, 186, 640, 174, "coal")
    p.shape([(0, 85), (135, 26), (427, 26), (568, 123), (546, 203), (138, 212), (0, 172)], "wall_light")
    p.box(182, 42, 275, 145, "ink")
    p.box(190, 50, 259, 129, "mist")
    p.box(191, 50, 255, 45, "sky")
    p.shape([(191, 169), (191, 133), (251, 133), (251, 121), (306, 121), (306, 148),
             (351, 148), (351, 110), (418, 110), (418, 143), (449, 143), (449, 179)], "water")
    p.stroke([(349, 153), (355, 81), (416, 81), (416, 124)], "steel", 3)
    p.box(316, 46, 6, 138, "ink")
    p.box(185, 112, 267, 5, "deep")
    p.box(176, 181, 287, 8, "oak")
    p.box(199, 75, 79, 2, "#a1aba2")
    p.box(219, 80, 34, 1, "frost")
    p.stroke([(328, 101), (373, 55)], "#9aaba5", 2)
    p.stroke([(338, 101), (361, 78)], "#a0b2ac")
    p.stroke([(415, 151), (436, 128)], "#97a7a1", 2)
    p.box(193, 176, 75, 2, "frost")
    p.stroke([(0, 38), (78, 38), (82, 30), (162, 30)], "steel", 2)
    p.stroke([(562, 26), (562, 49), (639, 49)], "coal", 3)
    p.box(564, 42, 22, 3, "steel")
    p.box(23, 210, 136, 5, "beam")
    p.box(479, 225, 145, 9, "beam")
    p.box(485, 228, 134, 2, "steel")
    fittings(p)
    p.shape([(500, 0), (506, 0), (506, 48), (529, 70), (478, 70), (500, 48)], "ink")
    p.box(477, 71, 52, 4, "amber")
    p.box(488, 75, 29, 2, "lamp")
    p.save("shop_rear", "shop rear")
    q = Plate(640, 360)
    q.shape([(0, 222), (81, 206), (555, 206), (639, 222),
             (639, 359), (0, 359)], "beam")
    q.shape([(0, 224), (86, 209), (552, 209), (639, 225),
             (639, 312), (0, 312)], "oak")
    q.shape([(212, 210), (543, 210), (624, 241), (583, 272), (291, 282)], "grain")
    q.shape([(413, 214), (548, 211), (587, 230), (560, 244), (440, 241)], "oak_lit")
    for yy, skew in [(240, 6), (269, 5), (295, 3)]:
        q.stroke([(0, yy + skew), (121, yy), (521, yy), (639, yy + skew)], "beam", 2)
        q.stroke([(167, yy + 2), (446, yy + 2)], "grain", 2)
    q.box(0, 311, 640, 4, "oak_lit")
    q.box(0, 315, 640, 10, "ink")
    q.box(12, 331, 616, 3, "grain")
    for x, y, width in [(21, 231, 44), (64, 255, 28), (109, 217, 33), (174, 229, 49),
                         (224, 251, 54), (287, 261, 48), (395, 235, 31), (467, 259, 55),
                         (519, 285, 48), (573, 238, 34), (53, 304, 45), (209, 302, 72)]:
        q.stroke([(x, y), (x + width, y - 1), (x + width + 11, y - 1)], "grain", 1)
    q.shape([(228, 241), (391, 241), (417, 281), (215, 281)], "ink")
    q.shape([(231, 241), (387, 241), (408, 276), (222, 276)], "coal")
    q.stroke([(234, 245), (384, 245), (398, 270), (228, 270)], "canvas", 2)
    q.box(12, 348, 616, 2, "deep")
    q.save("shop_counter", "shop foreground")
    p = Plate(640, 360, "deep")
    p.box(26, 29, 587, 271, "wall")
    p.box(26, 30, 587, 6, "wall_edge")
    fittings(p)
    p.shape([(0, 218), (560, 192), (639, 210), (639, 359), (0, 359)], "beam")
    p.shape([(0, 224), (549, 203), (639, 219), (639, 309), (0, 330)], "oak")
    p.box(231, 54, 164, 102, "ink")
    p.box(236, 59, 154, 92, "mist")
    p.box(239, 61, 148, 34, "steel")
    p.box(311, 58, 6, 94, "deep")
    p.box(229, 150, 167, 9, "oak")
    p.shape([(430, 230), (489, 218), (533, 236), (467, 253)], "oak_lit")
    p.stroke([(472, 235), (487, 169), (464, 141)], "ink", 6)
    p.shape([(437, 153), (457, 130), (478, 133), (487, 155)], "grain")
    p.box(442, 153, 42, 7, "lamp")
    p.save("work_room", "office, inventory, evening")
    p.box(17, 159, 218, 74, "ink")
    p.box(17, 159, 218, 65, "linen")
    p.box(29, 177, 194, 3, "paper")
    p.box(29, 197, 194, 2, "paper")
    p.save("intro_clinic", "medical desk")


# Actor-specific color ramps and haircut/silhouette variations. These IDs are
# public lookups. The artwork makes no claim about visitor stats or resources.
ACTORS = {
    "G01": ("olive", "canvas", "skin_lit", "cap"), "G02": ("blue", "steel", "skin", "crop"),
    "G03": ("red", "red_lit", "skin_lit", "long"), "G04": ("teal", "olive_lit", "skin", "wrap"),
    "G05": ("canvas", "paper", "skin_lit", "crop"), "G06": ("coal", "steel", "skin_dark", "cap"),
    "G07": ("oak", "oak_lit", "skin", "long"), "G08": ("blue", "mist", "skin_lit", "cap"),
    "G09": ("olive", "teal", "skin", "wrap"), "G10": ("coal", "wall_edge", "skin_lit", "wrap"),
    "G11": ("red", "canvas", "skin", "cap"), "G12": ("steel", "teal", "skin_dark", "crop"),
    "marcus": ("blue", "canvas", "skin_lit", "crop"), "ian": ("olive", "amber", "skin_lit", "long"),
    "alpha_broker": ("oak", "paper", "skin", "cap"),
    "jack": ("olive", "steel", "skin", "crop"), "viktor": ("coal", "olive", "skin_lit", "cap"),
    "sora": ("red", "oak_lit", "skin", "long"), "tan": ("canvas", "teal", "skin", "wrap"),
    "alexei": ("oak", "steel", "skin_lit", "crop"),

}


def portrait(actor, coat, edge, skin, hair):
    p = Plate(132, 163)
    p.shape([(3, 162), (8, 119), (18, 99), (39, 89), (50, 81), (45, 60),
             (46, 22), (55, 9), (68, 4), (87, 9), (98, 21), (103, 56), (94, 83),
             (93, 89), (114, 99), (127, 121), (131, 162)], "ink")
    p.shape([(9, 162), (13, 119), (23, 103), (48, 92), (65, 100), (87, 92),
             (110, 102), (122, 121), (126, 162)], coat)
    p.shape([(15, 137), (18, 116), (31, 106), (49, 99), (61, 113), (56, 128), (29, 135)], edge)
    p.shape([(78, 107), (87, 98), (109, 106), (121, 122), (125, 160), (95, 143)], "deep")
    p.box(66, 113, 4, 50, "deep")
    p.stroke([(23, 114), (39, 108), (49, 114), (59, 126)], coat, 2)
    p.stroke([(20, 144), (24, 133), (41, 131)], "deep", 2)
    p.stroke([(104, 128), (112, 136), (117, 154)], coat, 2)
    if actor in ("marcus", "alexei", "G02", "G10"):
        p.stroke([(54, 93), (64, 106), (77, 106), (88, 92)], edge, 4)
        p.box(70, 116, 3, 18, "steel")
    elif actor in ("ian", "sora", "G03", "G07"):
        p.stroke([(51, 95), (54, 119), (67, 127), (79, 122), (83, 99)], "linen", 4)
    else:
        p.stroke([(11, 152), (23, 141), (31, 140)], edge, 3)
    p.box(26, 139, 31, 3, "deep")
    p.box(30, 143, 22, 2, edge)
    p.shape([(54, 83), (89, 77), (91, 94), (76, 112), (63, 109), (49, 94)], "skin_dark")
    p.shape([(51, 33), (60, 16), (82, 14), (96, 27), (97, 65), (89, 81),
             (77, 94), (63, 89), (52, 77)], "skin_dark")
    p.shape([(57, 37), (64, 22), (84, 20), (94, 30), (93, 61), (88, 78),
             (76, 84), (64, 80), (55, 68)], skin)
    p.shape([(57, 42), (65, 28), (72, 29), (70, 51), (60, 60), (55, 56)], "skin_lit" if skin != "skin_dark" else "skin")
    p.box(50, 51, 7, 13, "skin")
    if hair == "cap":
        p.shape([(45, 33), (48, 16), (58, 8), (80, 5), (94, 11), (100, 23),
                 (113, 28), (109, 33), (72, 34), (58, 39)], "deep")
        p.shape([(50, 28), (56, 16), (65, 13), (83, 10), (94, 19), (79, 25)], edge)
    elif hair == "wrap":
        p.shape([(44, 36), (51, 16), (63, 9), (82, 8), (98, 20), (102, 42),
                 (98, 67), (91, 39), (81, 26), (58, 32), (54, 57)], edge)
        p.stroke([(49, 76), (65, 99), (90, 90), (98, 72)], edge, 8)
    else:
        p.shape([(45, 44), (48, 24), (57, 12), (70, 8), (88, 12),
                 (98, 25), (97, 47), (85, 25), (67, 31), (56, 50)], "beam")
        if hair == "long":
            p.shape([(49, 41), (58, 45), (53, 76), (63, 92), (53, 101), (43, 85)], "beam")
            p.stroke([(91, 32), (97, 42), (96, 74), (103, 89)], "beam", 8)
    p.box(59, 50, 12, 2, "beam")
    p.box(81, 48, 10, 2, "beam")
    p.box(65, 54, 3, 3, "deep")
    p.box(85, 52, 3, 3, "deep")
    p.stroke([(75, 53), (72, 65), (77, 65)], "skin_dark", 2)
    p.stroke([(69, 74), (75, 73), (83, 73)], "skin_dark", 2)
    if actor in ("marcus", "G01", "G08", "alpha_broker", "viktor"):
        p.shape([(60, 69), (67, 77), (83, 77), (92, 69), (87, 81), (77, 89), (65, 86)], "skin_dark")
        p.box(62, 70, 5, 2, "skin_lit")
    elif actor in ("G05", "G12", "ian"):
        p.stroke([(57, 52), (69, 52), (71, 58), (58, 58), (57, 52)], "steel", 1)
        p.stroke([(71, 54), (79, 54), (80, 50), (94, 50), (92, 56), (80, 56)], "steel", 1)
    p.save("actors/" + actor, "visitor portrait", (0.5, 1.0))


def article(key, kind, color, label):
    p = Plate(122, 86)
    if kind in ("radio", "radio_back", "case", "meter", "recorder", "module"):
        p.shape([(8, 26), (22, 13), (98, 13), (114, 24), (114, 70), (103, 78),
                 (13, 78), (6, 66)], "ink")
        p.shape([(10, 26), (24, 17), (98, 17), (109, 25), (103, 32), (12, 33)], "steel_lit")
        p.box(11, 33, 96, 37, color)
        p.box(15, 35, 88, 3, "canvas")
        p.box(11, 70, 94, 4, "deep")
        if kind == "radio":
            p.stroke([(20, 17), (20, 8), (95, 8)], "steel_lit", 2)
            p.box(17, 41, 47, 24, "deep")
            for y in range(44, 64, 4):
                p.box(21, y, 39, 1, "steel")
            p.box(71, 40, 27, 9, "ink")
            p.box(74, 42, 20, 4, "olive_lit")
            p.box(75, 53, 17, 13, "ink")
            p.box(78, 54, 11, 8, "steel_lit")
        elif kind == "radio_back":
            p.box(15, 40, 52, 24, "deep")
            p.box(19, 43, 44, 18, color)
            p.box(34, 47, 13, 2, "steel_lit")
            p.box(73, 44, 26, 16, "paper")
            p.box(76, 47, 19, 2, "beam")
            p.box(76, 53, 11, 2, "beam")
        elif kind == "module":
            p.box(17, 39, 81, 24, label)
            for xx in (21, 31, 41, 51, 61, 71, 81, 91):
                p.box(xx, 53, 3, 9, "steel_lit")
            p.box(34, 42, 49, 9, "deep")
        elif kind == "case":
            p.box(42, 10, 38, 6, "deep")
            p.box(48, 9, 26, 3, "steel_lit")
            p.box(20, 35, 8, 11, "steel")
            p.box(89, 35, 8, 11, "steel")
            p.box(38, 49, 32, 10, label)
        else:
            p.box(20, 41, 49, 15, "ink")
            p.box(24, 43, 38, 9, "olive_lit")
            p.box(76, 43, 16, 19, "deep")
            p.box(80, 46, 8, 11, label)
    elif kind in ("watch", "watch_back"):
        p.shape([(38, 4), (62, 3), (67, 22), (77, 27), (87, 41), (84, 57),
                 (71, 67), (72, 84), (45, 85), (42, 69), (29, 62), (24, 47),
                 (29, 32), (39, 25)], "ink")
        p.shape([(43, 8), (57, 7), (62, 32), (68, 62), (68, 80), (49, 81), (44, 64)], color)
        for yy in (11, 17, 23, 66, 73):
            p.box(46, yy, 13, 2, "oak_lit")
        p.shape([(44, 26), (66, 26), (79, 34), (83, 47), (78, 58), (67, 65),
                 (45, 64), (33, 56), (29, 45), (34, 33)], "steel_lit")
        p.shape([(46, 30), (67, 30), (77, 37), (80, 46), (74, 55), (66, 61),
                 (45, 60), (35, 54), (32, 45), (37, 36)], label)
        if kind == "watch":
            p.stroke([(57, 37), (56, 45), (65, 50)], "ink", 2)
            for x, y in [(55, 33), (55, 56), (38, 45), (73, 45)]:
                p.box(x, y, 3, 2, "ink")
        else:
            p.box(48, 42, 19, 2, "steel")
            p.box(52, 47, 12, 2, "steel")
    elif kind in ("can", "jar", "coil"):
        p.shape([(29, 17), (41, 9), (82, 9), (94, 17), (97, 25), (97, 71),
                 (87, 80), (37, 80), (26, 72), (26, 24)], "ink")
        p.shape([(30, 25), (39, 19), (87, 19), (93, 26), (93, 68),
                 (84, 75), (40, 75), (30, 70)], color)
        p.shape([(31, 22), (40, 13), (82, 13), (93, 21), (83, 28), (40, 28)], "steel_lit")
        p.stroke([(41, 17), (77, 17), (85, 21), (76, 24), (41, 24)], "steel", 2)
        if kind == "coil":
            p.shape([(44, 20), (52, 15), (71, 15), (81, 20), (72, 24), (49, 24)], "ink")
        else:
            p.box(32, 36, 58, 25, label)
            p.box(34, 37, 5, 22, "linen")
            p.box(45, 44, 34, 4, "linen")
            p.box(45, 51, 21, 3, "paper")
    elif kind in ("wrench", "pliers"):
        p.shape([(8, 56), (11, 42), (29, 31), (45, 36), (78, 23), (95, 10),
                 (112, 12), (110, 21), (102, 27), (111, 34), (101, 43), (85, 42),
                 (53, 56), (39, 71), (20, 75), (9, 66)], "ink")
        p.shape([(13, 54), (19, 43), (32, 37), (46, 42), (81, 29), (94, 16),
                 (105, 15), (96, 25), (99, 32), (106, 34), (98, 39), (82, 37),
                 (48, 53), (36, 66), (22, 70), (14, 63)], "steel_lit")
        p.stroke([(21, 61), (33, 57), (47, 47), (86, 33)], "steel", 4)
        if kind == "pliers":
            p.stroke([(20, 56), (52, 43), (64, 51), (22, 75)], color, 7)
            p.box(54, 39, 11, 9, "steel")
    elif kind in ("flashlight", "battery"):
        p.shape([(11, 41), (35, 26), (75, 26), (91, 15), (106, 15), (115, 26),
                 (115, 51), (99, 66), (85, 66), (74, 58), (31, 68), (12, 59)], "ink")
        p.shape([(15, 43), (36, 30), (84, 28), (103, 19), (110, 28), (108, 47),
                 (97, 59), (84, 60), (74, 52), (31, 62), (16, 55)], color)
        p.stroke([(29, 44), (78, 35), (97, 33)], label, 3)
        p.shape([(95, 20), (104, 20), (110, 27), (110, 44), (103, 51), (96, 48)], "steel_lit")
    else:
        p.shape([(12, 20), (88, 12), (111, 25), (111, 69), (26, 79), (11, 63)], "ink")
        p.shape([(15, 21), (87, 16), (106, 28), (28, 35)], label)
        p.shape([(28, 36), (106, 29), (106, 65), (28, 75)], color)
        p.shape([(15, 24), (28, 36), (28, 74), (15, 61)], "paper")
        p.shape([(37, 40), (94, 34), (94, 53), (37, 59)], label)
        p.stroke([(44, 45), (85, 41)], "linen", 3)
        p.stroke([(44, 51), (71, 49)], "paper", 2)
    p.save("items/" + key, "public model art")


ITEMS = {
    "portable_radio": ("radio", "olive", "amber"), "radio_r003": ("radio", "blue", "amber"),
    "portable_radio_back": ("radio_back", "olive", "amber"),
    "fictional_watch_p2": ("watch", "oak", "linen"), "fictional_watch_p2_back": ("watch_back", "oak", "frost"),
    "utility_01_field_radio": ("radio", "teal", "amber"),
    "utility_10_control_module": ("module", "blue", "teal"),
    "abstract_module_a": ("module", "olive", "canvas"), "abstract_module_b": ("module", "coal", "red"),
    "canned_food": ("can", "paper", "red"), "watch": ("watch", "coal", "steel_lit"),
    "rad1": ("box", "canvas", "linen"),
    "demo_tool": ("wrench", "steel", "teal"), "demo_electronics": ("meter", "coal", "amber"),
    "fictional_gear": ("case", "olive", "paper"), "demo_service_10": ("case", "steel", "paper"),
    "demo_service_5": ("case", "oak", "paper"), "f3_module_a": ("module", "teal", "olive"),
    "battery": ("battery", "blue", "amber"), "demo_hygiene": ("box", "teal", "olive_lit"),
    "food_01_sardines": ("can", "blue", "teal"), "food_02_canned_meat": ("can", "red", "oak"),
    "food_03_hardtack": ("box", "oak_lit", "olive"), "food_04_canned_beans": ("can", "olive", "red"),
    "food_05_oats": ("box", "paper", "oak_lit"), "food_06_pasta": ("box", "oak_lit", "red_lit"),
    "food_07_instant_soup": ("box", "olive", "red_lit"), "food_08_pickled_vegetables": ("jar", "olive", "teal"),
    "food_09_milk_powder": ("can", "paper", "blue"), "food_10_instant_coffee": ("jar", "oak", "amber"),
    "medical_01_field_bandage": ("box", "paper", "olive"), "medical_02_first_aid_kit": ("case", "red", "linen"),
    "medical_03_painkillers": ("box", "teal", "blue"), "medical_04_antiseptic": ("jar", "teal", "blue"),
    "medical_05_syringe_kit": ("box", "olive", "paper"), "medical_06_soap": ("box", "teal", "olive"),
    "medical_07_matches": ("box", "red", "amber"), "medical_08_candles": ("box", "oak_lit", "olive"),
    "medical_09_tooth_powder": ("can", "blue", "teal"), "medical_10_water_tablets": ("box", "olive", "blue"),
    "utility_02_flashlight": ("flashlight", "olive", "amber"),
    "utility_03_aa_batteries": ("battery", "red", "paper"), "utility_04_power_bank": ("recorder", "blue", "steel"),
    "utility_05_wrench": ("wrench", "steel", "teal"), "utility_06_pliers": ("pliers", "red", "steel"),
    "utility_07_electrical_tape": ("coil", "coal", "steel"),
    "utility_08_multimeter": ("meter", "coal", "amber"), "utility_09_recorder": ("recorder", "teal", "blue"),
}


def fixtures():
    p = Plate(65, 58)
    p.shape([(7, 46), (19, 32), (31, 38), (19, 55), (13, 56)], "ink")
    p.stroke([(14, 51), (26, 37)], "oak_lit", 5)
    p.shape([(20, 12), (33, 3), (50, 3), (62, 15), (62, 32), (52, 44),
             (35, 45), (23, 38), (17, 28)], "ink")
    p.shape([(23, 13), (34, 7), (48, 7), (58, 17), (58, 30), (50, 40),
             (36, 41), (26, 35), (21, 26)], "steel_lit")
    p.shape([(26, 17), (35, 11), (48, 11), (54, 19), (54, 30), (47, 37),
             (35, 37), (27, 31)], "water")
    p.stroke([(29, 19), (37, 14), (45, 14)], "frost", 3)
    p.save("lens", "inspection tool")
    p = Plate(70, 54)
    p.shape([(3, 9), (31, 5), (35, 10), (62, 7), (69, 43), (40, 50),
             (33, 47), (8, 51)], "deep")
    p.shape([(6, 9), (29, 8), (34, 13), (38, 48), (30, 43), (9, 47)], "paper")
    p.shape([(36, 13), (62, 9), (66, 43), (39, 48)], "linen")
    for y in (19, 26, 34):
        p.stroke([(11, y), (27, y - 3)], "oak_lit")
        p.stroke([(42, y), (59, y - 3)], "paper")
    p.save("guide", "open reference")
    p = Plate(71, 88)
    p.shape([(6, 3), (57, 3), (65, 11), (65, 84), (6, 84)], "paper")
    p.shape([(6, 3), (57, 3), (57, 12), (65, 12), (65, 82), (6, 82)], "linen")
    for y in (20, 38, 53, 68):
        p.box(12, y, 46, 1, "paper")
    p.save("paper_slip", "unlettered receipt")
    p = Plate(70, 48)
    p.shape([(4, 20), (14, 15), (57, 15), (66, 23), (66, 43), (4, 43)], "ink")
    p.box(9, 24, 51, 15, "coal")
    p.shape([(7, 12), (18, 4), (55, 4), (66, 12), (64, 25), (53, 28),
             (47, 18), (24, 18), (18, 28), (6, 26)], "deep")
    p.stroke([(11, 13), (21, 8), (55, 8), (62, 13)], "steel", 3)
    for x in range(28, 46, 6):
        for y in range(24, 36, 5):
            p.box(x, y, 3, 2, "canvas")
    p.save("phone", "contact terminal")
    for key, fill, rim in [("stock_cell", "coal", "olive"), ("tray_cell", "beam", "grain")]:
        p = Plate(32, 32, "ink")
        p.box(1, 1, 30, 29, fill)
        p.box(1, 1, 30, 2, rim)
        p.box(1, 3, 2, 26, rim)
        p.save(key, "grid cell")


SURFACES = {
    "metal": ("#788382", "#aeb8ac", "#4f605e", "#d0d4c3"),
    "plastic": ("#656b5b", "#89917c", "#4a5147", "#adb39a"),
    "paper": ("#bcaa85", "#d3c5a2", "#8c775a", "#e9dab4"),
    "fabric": ("#75775e", "#92937a", "#4e5546", "#b2aa86"),
    "glass": ("#628489", "#8fa9aa", "#435e66", "#c9e0d6"),
    "neutral": ("#777b74", "#92958b", "#505950", "#bdbfb0"),
    "parallel": ("#707975", "#919b90", "#535e56", "#bfc7b7"),
    "cross": ("#78786a", "#a19e8e", "#555747", "#c6c4af"),
}


def surfaces():
    for family, (base, lit, shade, exposed) in SURFACES.items():
        p = Plate(96, 96, base)
        if family in ("metal", "neutral", "parallel", "cross"):
            for x, y, w, h in [(5, 9, 40, 2), (24, 17, 71, 4), (3, 39, 66, 3),
                               (42, 52, 54, 2), (8, 67, 41, 5), (32, 86, 64, 3)]:
                p.box(x, y, w, h, lit if x % 2 == 0 else shade)
            if family == "cross":
                for x in (19, 39, 59, 79):
                    p.stroke([(x, 0), (x + 16, 95)], shade, 2)
        elif family == "plastic":
            p.shape([(0, 0), (96, 0), (96, 23), (65, 29), (18, 22), (0, 30)], lit)
            p.shape([(0, 71), (29, 62), (69, 64), (96, 52), (96, 96), (0, 96)], shade)
            for x, y, w in [(11, 32, 15), (44, 40, 26), (69, 33, 20), (22, 50, 20)]:
                p.box(x, y, w, 2, lit)
        elif family == "paper":
            p.shape([(0, 6), (27, 2), (71, 15), (96, 13), (96, 31), (42, 26), (0, 44)], lit)
            p.stroke([(0, 80), (26, 69), (57, 71), (96, 56)], shade, 2)
            p.stroke([(2, 83), (26, 72), (57, 73), (96, 59)], lit, 3)
        elif family == "fabric":
            for y in range(1, 96, 8):
                p.box(0, y, 96, 2, shade)
                for x in range((y // 8 % 2) * 4, 96, 8):
                    p.box(x, y, 4, 6, lit)
        else:
            p.shape([(0, 50), (63, 0), (80, 0), (0, 64)], lit)
            p.shape([(26, 96), (96, 34), (96, 49), (47, 96)], shade)
            p.stroke([(8, 52), (61, 8)], exposed, 2)
        p.save(f"surfaces/{family}_base", "observation and guide base")
        if family in ("parallel", "cross"):
            continue
        for variant in range(4):
            q = Plate(96, 96)
            a, b = [(18, 29), (26, 40), (34, 22), (14, 45)][variant]
            if family == "glass":
                q.stroke([(a, b), (a + 18, b + 8), (a + 25, b + 6), (a + 44, b + 23)], exposed, 2)
                q.stroke([(a + 20, b + 8), (a + 28, b - 8), (a + 42, b - 11)], shade, 2)
                q.stroke([(a + 25, b + 12), (a + 18, b + 25), (a + 23, b + 32)], exposed, 2)
            elif family == "paper":
                q.shape([(a, b), (a + 18, b - 8), (a + 37, b - 4), (a + 42, b + 3),
                         (a + 33, b + 12), (a + 12, b + 10)], shade)
                q.shape([(a + 3, b), (a + 17, b - 6), (a + 34, b - 2), (a + 29, b + 5),
                         (a + 16, b + 2), (a + 8, b + 6)], exposed)
            elif family == "fabric":
                q.shape([(a, b), (a + 23, b - 12), (a + 31, b - 8), (a + 35, b + 1),
                         (a + 14, b + 9)], shade)
                for i in range(5):
                    q.stroke([(a + i * 6, b - i), (a + i * 6 + 8, b + 8 - i)], exposed, 2)
            else:
                q.stroke([(a, b + 21), (a + 16, b + 10), (a + 38, b + 7), (a + 52, b)], shade, 3)
                q.stroke([(a + 6, b + 21), (a + 22, b + 11), (a + 37, b + 10)], exposed, 2)
                if family == "plastic":
                    q.shape([(a + 12, b + 24), (a + 30, b + 15), (a + 42, b + 17),
                             (a + 36, b + 24), (a + 17, b + 29)], lit)
                else:
                    q.stroke([(a + 7, b + 14), (a + 25, b + 4), (a + 42, b + 2)], exposed)
            q.save(f"surfaces/{family}_wear_{variant + 1}", "deterministic observed marks and comparison")


def main():
    harbor()
    rooms()
    for actor, design in ACTORS.items():
        portrait(actor, *design)
    for key, design in ITEMS.items():
        article(key, *design)
    fixtures()
    surfaces()
    (ROOT / "manifest.json").write_text(json.dumps({
        "source": "game/tools/paint_rx3_pixel_art.py",
        "provenance": "Original pixel-coordinate layers authored for EXIT NOT INCLUDED. No external art sources.",
        "screen_grid": [640, 360],
        "palette": COLORS,
        "assets": assets,
    }, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()

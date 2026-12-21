# -*- coding: utf-8 -*-
"""Generate territory maps for the Han battle report from replay events."""
import json, collections, os
from PIL import Image, ImageDraw, ImageFont

BASE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(BASE)
OUT = os.path.join(ROOT, "images")
os.makedirs(OUT, exist_ok=True)

with open(os.path.join(ROOT, "data", "events_t109.json"), encoding="utf-8") as f:
    EVENTS = json.load(f)
with open(os.path.join(ROOT, "data", "report_data.json"), encoding="utf-8") as f:
    REPORT = json.load(f)

CIV = {
    0: ("大汉", "刘彻", "#c0392b"),
    1: ("奥地利", "玛丽亚·特蕾西亚", "#e6dfd1"),
    2: ("祖鲁", "沙卡", "#b9770e"),
    3: ("荷兰", "威廉·奥兰治", "#ef8a25"),
    4: ("匈人", "阿提拉", "#8d7aa6"),
    5: ("摩洛哥", "艾哈迈德·曼苏尔", "#3fa36a"),
    6: ("阿拉伯", "哈伦·拉希德", "#d3b13a"),
    7: ("暹罗", "兰甘亨", "#c455a1"),
    8: ("蒙古", "铁木真", "#4a8fd0"),
    9: ("英格兰", "伊丽莎白", "#9cc3e6"),
    10: ("迦太基", "狄多", "#a077c7"),
    11: ("罗马", "奥古斯都·恺撒", "#a5b36b"),
}
CAPITALS = {}
for e in EVENTS:
    if e["type"] == 1 and e["turn"] == 0 and e["tiles"]:
        CAPITALS[(e["tiles"][0][0], e["tiles"][0][1])] = e["civ"]
CAPITALS[(53, 27)] = 0  # 长安

CITY_FOUND = {}   # tile -> (name, founder, turn)
for e in EVENTS:
    if e["type"] == 1 and e["tiles"]:
        x, y = e["tiles"][0]
        CITY_FOUND[(x, y)] = (e["text"].replace("建立。", "").strip(), e["civ"], e["turn"])
CITY_TRANSFER = collections.defaultdict(list)
for e in EVENTS:
    if e["type"] == 3:
        for t in e["tiles"]:
            CITY_TRANSFER[(t[0], t[1])].append((e["turn"], e["civ"]))


def state_at(turn):
    own = {}
    for e in EVENTS:
        if e["turn"] > turn:
            break
        if e["type"] == 2:
            for x, y in e["tiles"]:
                own[(x, y)] = e["civ"]
        elif e["type"] == 3:
            for x, y in e["tiles"]:
                own[(x, y)] = e["civ"]
    cities = {}
    for tile, (name, founder, ft) in CITY_FOUND.items():
        if ft > turn:
            continue
        owner = founder
        for tt, cc in CITY_TRANSFER.get(tile, []):
            if tt <= turn:
                owner = cc
        cities[tile] = (name, owner)
    return own, cities


def hex2rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def darken(h, f):
    r, g, b = hex2rgb(h)
    return (int(r * f), int(g * f), int(b * f))


def mix(a, b, f):
    return tuple(int(a[i] * (1 - f) + b[i] * f) for i in range(3))


FONT_TITLE = r"C:\Windows\Fonts\STKAITI.TTF"
FONT_BODY = r"C:\Windows\Fonts\msyh.ttc"
FONT_BOLD = r"C:\Windows\Fonts\msyhbd.ttc"

TILE = 12
X0, Y0 = 4, 2
X1, Y1 = 128, 84
MAP_W = (X1 - X0) * TILE
MAP_H = (Y1 - Y0) * TILE
TOP = 168
BOTTOM = 168
W = MAP_W + 64
H = TOP + MAP_H + BOTTOM

BG = (13, 15, 18)
GRID = (30, 34, 40)
UNOWNED = (20, 22, 26)
GOLD = (212, 175, 92)
CREAM = (240, 231, 210)
MUTED = (150, 145, 132)


def tile_xy(x, y):
    # Civ5 grid coordinates have their origin at the bottom-left and y increasing northwards,
    # so flip y for the screen (north at the top).
    return 32 + (x - X0) * TILE, TOP + (Y1 - y) * TILE


def draw_map(turn, title, subtitle, filename):
    own, cities = state_at(turn)
    img = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(img)

    # map panel
    panel_x, panel_y = 32, TOP
    d.rectangle([panel_x - 2, panel_y - 2, panel_x + MAP_W + 2, panel_y + MAP_H + 2], outline=(58, 50, 38), width=2)
    # grid + unowned
    d.rectangle([panel_x, panel_y, panel_x + MAP_W, panel_y + MAP_H], fill=UNOWNED)
    for gx in range(X0, X1 + 1):
        px = panel_x + (gx - X0) * TILE
        d.line([px, panel_y, px, panel_y + MAP_H], fill=GRID, width=1)
    for gy in range(Y0, Y1 + 1):
        py = panel_y + (gy - Y0) * TILE
        d.line([panel_x, py, panel_x + MAP_W, py], fill=GRID, width=1)

    # tiles
    for (x, y), civ in own.items():
        if not (X0 <= x <= X1 and Y0 <= y <= Y1):
            continue
        px, py = tile_xy(x, y)
        if civ in CIV:
            col = darken(CIV[civ][2], 0.82 if civ == 0 else 0.55)
        else:
            col = (66, 76, 88)
        d.rectangle([px + 1, py + 1, px + TILE - 1, py + TILE - 1], fill=col)

    # Han border highlight
    for (x, y), civ in own.items():
        if civ != 0:
            continue
        px, py = tile_xy(x, y)
        for dx, dy, line in ((-1, 0, [px, py, px, py + TILE]), (1, 0, [px + TILE, py, px + TILE, py + TILE]),
                             (0, -1, [px, py, px + TILE, py]), (0, 1, [px, py + TILE, px + TILE, py + TILE])):
            if own.get((x + dx, y + dy)) != 0:
                d.line(line, fill=GOLD, width=2)

    # titles
    f_title = ImageFont.truetype(FONT_TITLE, 54)
    f_sub = ImageFont.truetype(FONT_BODY, 22)
    d.text((32, 26), title, font=f_title, fill=CREAM)
    d.text((34, 98), subtitle, font=f_sub, fill=MUTED)

    # compass (north up)
    cx, cy = 32 + MAP_W - 46, TOP + 44
    d.line([cx, cy - 20, cx, cy + 14], fill=GOLD, width=2)
    d.polygon([(cx, cy - 30), (cx - 7, cy - 16), (cx + 7, cy - 16)], fill=GOLD)
    d.text((cx - 9, cy + 18), "北", font=ImageFont.truetype(FONT_BOLD, 16), fill=CREAM)

    # seal
    sx, sy, ss = W - 122, 28, 84
    d.rounded_rectangle([sx, sy, sx + ss, sy + ss], radius=8, fill=(150, 32, 24), outline=(212, 175, 92), width=2)
    f_seal = ImageFont.truetype(FONT_TITLE, 54)
    bbox = d.textbbox((0, 0), "汉", font=f_seal)
    d.text((sx + (ss - (bbox[2] - bbox[0])) / 2 - bbox[0], sy + (ss - (bbox[3] - bbox[1])) / 2 - bbox[1] - 2), "汉", font=f_seal, fill=(244, 232, 204))

    # cities: markers first, then labels with a simple collision-avoiding layout
    f_city = ImageFont.truetype(FONT_BOLD, 16)
    f_cap = ImageFont.truetype(FONT_BOLD, 14)
    f_small = ImageFont.truetype(FONT_BODY, 13)

    def in_bounds(cx, cy):
        return X0 <= cx <= X1 and Y0 <= cy <= Y1

    occupied = []
    for (cx, cy), (name, owner) in sorted(cities.items()):
        if not in_bounds(cx, cy):
            continue
        px, py = tile_xy(cx, cy)
        if owner == 0:
            cap = (cx, cy) in CAPITALS
            r = 7 if cap else 5
            pts = [(px + TILE / 2, py + TILE / 2 - r), (px + TILE / 2 + r, py + TILE / 2),
                   (px + TILE / 2, py + TILE / 2 + r), (px + TILE / 2 - r, py + TILE / 2)]
            d.polygon(pts, fill=(246, 214, 120) if cap else (240, 196, 96), outline=(40, 24, 14))
        else:
            col = hex2rgb(CIV[owner][2]) if owner in CIV else (150, 165, 185)
            if (cx, cy) in CAPITALS:
                d.regular_polygon((px + TILE / 2, py + TILE / 2, 7), 5, rotation=0, fill=col, outline=(15, 15, 15))
            else:
                d.ellipse([px + 3, py + 3, px + TILE - 3, py + TILE - 3], fill=col, outline=(10, 10, 12))
        occupied.append((px - 1, py - 1, px + TILE + 1, py + TILE + 1))

    labels = []
    for (cx, cy), (name, owner) in sorted(cities.items()):
        if not in_bounds(cx, cy):
            continue
        cap = (cx, cy) in CAPITALS
        if owner == 0:
            labels.append((0, cx, cy, ("★" if cap else "") + name, f_city, (255, 240, 202), 3, (20, 12, 8)))
        elif cap:
            col = hex2rgb(CIV[owner][2]) if owner in CIV else (150, 165, 185)
            labels.append((1, cx, cy, name, f_cap, mix(col, (245, 240, 225), 0.45), 2, (8, 8, 10)))
    labels.sort(key=lambda t: (t[0], -t[2], t[1]))

    def overlaps(a, b):
        return not (a[2] < b[0] or a[0] > b[2] or a[3] < b[1] or a[1] > b[3])

    panel = (panel_x + 2, panel_y + 2, panel_x + MAP_W - 2, panel_y + MAP_H - 2)
    for prio, cx, cy, text_, font, fill, sw, sf in labels:
        px, py = tile_xy(cx, cy)
        bb = d.textbbox((0, 0), text_, font=font)
        w, h = bb[2] - bb[0], bb[3] - bb[1]
        cands = [
            (px + TILE + 2, py - h / 2 - 1),
            (px - w - 4, py - h / 2 - 1),
            (px + TILE + 2, py + 2),
            (px - w - 4, py + 2),
            (px + TILE + 2, py - h - 2),
            (px - w - 4, py - h - 2),
            (px + TILE / 2 - w / 2, py - h - 4),
            (px + TILE / 2 - w / 2, py + TILE + 2),
            (px + TILE + 2, py - h + 7),
            (px - w - 4, py - h + 7),
            (px + TILE + 2, py - 4),
            (px - w - 4, py - 4),
        ]
        chosen = None
        for x, y in cands:
            rect = (x - 2, y - 2, x + w + 2, y + h + 2)
            if rect[0] < panel[0] or rect[1] < panel[1] or rect[2] > panel[2] or rect[3] > panel[3]:
                continue
            if any(overlaps(rect, occ) for occ in occupied):
                continue
            chosen = (x, y, rect)
            break
        if chosen is None:
            x, y = px + TILE + 2, py - 11
            chosen = (x, y, (x - 2, y - 2, x + w + 2, y + h + 2))
        x, y, rect = chosen
        d.text((x - bb[0], y - bb[1]), text_, font=font, fill=fill, stroke_width=sw, stroke_fill=sf)
        occupied.append(rect)

    # legend
    ly = TOP + MAP_H + 30
    f_leg = ImageFont.truetype(FONT_BODY, 17)
    f_leg_b = ImageFont.truetype(FONT_BOLD, 17)
    lx = 32
    d.text((lx, ly), "图例", font=f_leg_b, fill=GOLD)
    lx += 60
    items = [(CIV[i][0], CIV[i][2]) for i in range(12)]
    for name, col in items:
        d.rectangle([lx, ly + 3, lx + 16, ly + 19], fill=darken(col, 0.82))
        d.text((lx + 22, ly), name, font=f_leg, fill=CREAM)
        lx += 22 + len(name) * 19 + 22
        if lx > W - 160:
            lx = 92
            ly += 32
    d.rectangle([lx, ly + 3, lx + 16, ly + 19], fill=(66, 76, 88))
    d.text((lx + 22, ly), "城邦", font=f_leg, fill=CREAM)
    # note
    d.text((32, H - 36), "据存档回放事件重建：色块为各势力已声明/占领的格子，边界为势力范围示意；★为文明初始首都", font=f_small, fill=MUTED)

    path = os.path.join(OUT, filename)
    img.save(path)
    print("saved", path, img.size)
    return path


def year_label(turn):
    if turn <= 50:
        return f"前{4000 - 70 * turn}年"
    y = (turn - 50) * 25 - 500
    if y <= 0:
        return f"公元{1}年" if y == 0 else f"前{-y}年"
    return f"公元{y}年"


if __name__ == "__main__":
    draw_map(40, "草创 · 第40回合", "公元前1200年 ｜ 汉：五城 · 积分535 · 人口38", "map_t040.png")
    draw_map(70, "东征 · 第70回合", "公元1年 ｜ 汉：十四城 · 积分1152 · 连下伦敦、约克", "map_t070.png")
    draw_map(91, "南洋 · 第91回合", "公元525年 ｜ 汉：十七城 · 积分1755 · 据素可泰", "map_t091.png")
    draw_map(109, "天下形势 · 第109回合", "公元975年 ｜ 存档数据：大汉二十七城 · 积分2577 · 人口419 · 科技49", "map_t109.png")

    # 2x2 evolution board
    names = ["map_t040.png", "map_t070.png", "map_t091.png", "map_t109.png"]
    ims = [Image.open(os.path.join(OUT, n)).convert("RGB") for n in names]
    cw, ch = 1100, int(1100 * ims[0].height / ims[0].width)
    gap = 24
    board = Image.new("RGB", (cw * 2 + gap * 3, ch * 2 + gap * 3), BG)
    bd = ImageDraw.Draw(board)
    for i, im in enumerate(ims):
        r = im.resize((cw, ch), Image.LANCZOS)
        x = gap + (i % 2) * (cw + gap)
        y = gap + (i // 2) * (ch + gap)
        board.paste(r, (x, y))
        bd.rectangle([x - 1, y - 1, x + cw, y + ch], outline=(70, 58, 40), width=2)
    board.save(os.path.join(OUT, "map_evolution.png"))
    print("saved map_evolution.png", board.size)

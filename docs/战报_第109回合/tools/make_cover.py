# -*- coding: utf-8 -*-
"""Compose a cover image from the mod's Liu Che leader art."""
import os
from PIL import Image, ImageDraw, ImageFont

BASE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(BASE)
OUT = os.path.join(ROOT, "assets")
os.makedirs(OUT, exist_ok=True)
REPO = os.path.dirname(os.path.dirname(ROOT))
SRC = os.path.join(REPO, "大汉帝国 - 刘彻", "Art", "Leaderscene", "Han_Diplo.dds")

FONT_KAI = r"C:\Windows\Fonts\STKAITI.TTF"
FONT_BODY = r"C:\Windows\Fonts\msyh.ttc"
FONT_BOLD = r"C:\Windows\Fonts\msyhbd.ttc"

im = Image.open(SRC).convert("RGBA")
W, H = im.size  # 1600x900

# dark gradient overlay: left side dark, fading to transparent
overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
op = overlay.load()
for x in range(W):
    fx = x / W
    a = max(0.0, 0.86 - fx * 1.15)
    a = min(0.86, a)
    for y in range(H):
        a2 = a
        # bottom vignette
        if y > H * 0.62:
            a2 = min(0.88, a2 + (y - H * 0.62) / (H * 0.38) * 0.45)
        op[x, y] = (6, 7, 9, int(a2 * 255))
im = Image.alpha_composite(im, overlay)
d = ImageDraw.Draw(im)

GOLD = (222, 186, 106, 255)
CREAM = (244, 235, 217, 255)
MUTED = (178, 170, 152, 255)

# top line
f_top = ImageFont.truetype(FONT_KAI, 30)
d.text((96, 78), "维 天 有 汉", font=f_top, fill=GOLD)
d.text((96, 120), "存 档 战 报", font=ImageFont.truetype(FONT_BODY, 18), fill=(190, 178, 152, 255))

# main title
f_title = ImageFont.truetype(FONT_KAI, 150)
d.text((84, 545), "大汉战报", font=f_title, fill=CREAM)
f_sub = ImageFont.truetype(FONT_KAI, 54)
d.text((96, 732), "武帝纪 · 第109回合", font=f_sub, fill=GOLD)
f_meta = ImageFont.truetype(FONT_BODY, 23)
d.text((99, 806), "公元975年 ｜ 史诗速度 ｜ 巨大地图 ｜ 皇帝难度 ｜ 大陆", font=f_meta, fill=MUTED)
f_small = ImageFont.truetype(FONT_BODY, 17)
d.text((99, 848), "据存档《刘彻_0109 AD-0975.Civ5Save》实录 · 回放数据重建", font=f_small, fill=(150, 142, 126, 255))

# seal
sx, sy, ss = W - 168, 62, 96
d.rounded_rectangle([sx, sy, sx + ss, sy + ss], radius=10, fill=(150, 32, 24, 240), outline=GOLD, width=3)
f_seal = ImageFont.truetype(FONT_KAI, 62)
bbox = d.textbbox((0, 0), "汉", font=f_seal)
d.text((sx + (ss - (bbox[2] - bbox[0])) / 2 - bbox[0], sy + (ss - (bbox[3] - bbox[1])) / 2 - bbox[1] - 3), "汉", font=f_seal, fill=(246, 234, 206, 255))

# thin gold frame inside
d.rectangle([28, 28, W - 29, H - 29], outline=(180, 148, 86, 120), width=1)

out = os.path.join(OUT, "cover.png")
im.convert("RGB").save(out, quality=95)
print("saved", out, im.size)

# -*- coding: utf-8 -*-
"""大汉帝国 · 模组更新总览海报（v3）

   v2 → v3 修正：
     ① 都护区块内容溢出底板（三条说明最后一条压到「美术」标题）
        → 区块 340 → 300，说明与侯国场景改为左右并排
     ② 「图标图集 0 张」：count_dds 用了 "../Art/Icons" 相对路径拼错
        → 改为绝对路径 os.path.join(R, "Art", "Icons")
     ③ 都护横幅改用徽记本身：Han_DuhuMark 是 45×180 的竖排 4 帧动画，
        取第一帧 (0,0,45,45) 当徽记
"""
import io
import os
import re

from PIL import Image, ImageDraw, ImageFont, ImageFilter

R = r"D:\Civ5Projects\Civilizations\Han_Liuche\大汉帝国 - 刘彻"
ART = os.path.join(R, "UI", "Art")
ICONS = os.path.join(R, "Art", "Icons")
TXT = os.path.join(R, "XML", "Text")
OUT = r"E:\CIV5MOD\22_art_output\poster"
os.makedirs(OUT, exist_ok=True)

W = 1800
MARGIN = 80
CW = W - MARGIN * 2

BG = (13, 19, 16)
PANEL = (22, 32, 26)
PANEL2 = (28, 40, 33)
GOLD = (201, 169, 97)
GOLD_HI = (232, 213, 163)
JADE = (90, 158, 120)
TEXT = (232, 226, 212)
TEXT_DIM = (150, 148, 138)

F_XING = r"C:\Windows\Fonts\STXINGKA.TTF"
F_SONG = r"C:\Windows\Fonts\STZHONGS.TTF"
F_HEI = r"C:\Windows\Fonts\msyhbd.ttc"
F_REG = r"C:\Windows\Fonts\msyh.ttc"

_c = {}
def F(p, s):
    k = (p, s)
    if k not in _c:
        _c[k] = ImageFont.truetype(p, s)
    return _c[k]


def dds(rel):
    return Image.open(os.path.join(ART, rel.replace("/", os.sep))).convert("RGBA")


def contain(im, box, bg=None):
    bw, bh = box
    sw, sh = im.size
    s = min(bw / sw, bh / sh)
    nw, nh = max(1, int(sw * s)), max(1, int(sh * s))
    im2 = im.resize((nw, nh), Image.LANCZOS)
    c = Image.new("RGBA", box, bg or (0, 0, 0, 0))
    c.paste(im2, ((bw - nw) // 2, (bh - nh) // 2), im2)
    return c


def cover(im, box):
    bw, bh = box
    sw, sh = im.size
    s = max(bw / sw, bh / sh)
    nw, nh = max(1, int(sw * s)), max(1, int(sh * s))
    im2 = im.resize((nw, nh), Image.LANCZOS)
    l, t = (nw - bw) // 2, (nh - bh) // 2
    return im2.crop((l, t, l + bw, t + bh))


def rounded(im, box, r=10, fill=None, outline=None, width=2):
    ImageDraw.Draw(im).rounded_rectangle(box, radius=r, fill=fill, outline=outline, width=width)


def grad_h(size, c0, c1):
    w, h = size
    g = Image.new("RGBA", (1, h))
    px = g.load()
    for y in range(h):
        t = y / max(1, h - 1)
        px[0, y] = tuple(int(c0[i] + (c1[i] - c0[i]) * t) for i in range(3)) + (255,)
    return g.resize((w, h), Image.BILINEAR)


# ---------------- 文本（取自模组文本表） ----------------
pool = {}
for f in os.listdir(TXT):
    if not f.endswith("_zh_CN.xml"):
        continue
    s = io.open(os.path.join(TXT, f), encoding="utf-8-sig").read()
    for m in re.finditer(r'<Row Tag="([^"]+)">\s*<Text>(.*?)</Text>', s, re.S):
        pool[m.group(1)] = m.group(2).strip()


def evt(eid, which="TITLE"):
    return pool.get("TXT_KEY_HAN_EVT_%s_%s" % (eid, which), eid)


ERAS = ["建元", "元光", "元朔", "元狩", "元鼎", "元封",
        "太初", "天汉", "太始", "征和", "后元"]
TH = [0, 24, 42, 60, 80, 102, 120, 140, 160, 180, 208]

TREASURES = [
    ("Sword", "赤帝子斩蛇剑", "洛阳武库"), ("Shachan", "素纱襌衣", "尚方"),
    ("Shou", "王莽头", "洛阳武库"),       ("Xishu", "受命于天", "洛阳武库"),
    ("Jie", "苏武持节", "麒麟阁"),         ("Hufu", "铜虎符", "麒麟阁"),
    ("Deng", "长信宫灯", "尚方"),         ("Jinren", "祭天金人", "麒麟阁"),
    ("Ding", "泗水捞鼎", "麒麟阁"),       ("Yuyi", "玉匣金缕", "尚方"),
]
HOUSES = [("Han_MifuSplash.dds", "洛阳武库", "汉室三宝", 3),
          ("Han_QilinSplash.dds", "麒麟阁", "武帝开边", 4),
          ("Han_ShangfangSplash.dds", "尚方", "器用之美", 3)]
MIL = ["公士", "上造", "簪袅", "不更", "大夫", "官大夫",
       "公乘", "五大夫", "右庶长", "大上造", "大庶长", "列侯"]
WU = ["造士", "闲舆卫", "良士", "元戎士", "官首", "秉铎",
      "千夫", "乐卿", "执戎", "政戾庶长", "军卫"]

avail = set(os.listdir(os.path.join(ART, "Events")))
EVT = [e for e in ("JY1", "YG1", "YD2", "HY4") if "Han_Evt_%s.dds" % e in avail] or ["JY1"]


def cnt(d):
    return len([f for f in os.listdir(d) if f.lower().endswith(".dds")]) if os.path.isdir(d) else 0


# ---------------- 高度 ----------------
H_HEADER = 560
H_STATS = 150
H_ERA = 430
H_EVT = 480
H_TREASURE = 1420
H_MERIT = 440
H_DUHU = 320
H_CMP = 1600
H_ART = 400
H_FOOT = 140
GAP = 34

TOTAL_H = (H_HEADER + 40 + H_STATS + H_ERA + H_EVT + H_TREASURE + H_MERIT
           + H_DUHU + H_CMP + H_ART + H_FOOT + GAP * 9 + 60)

print("画布 %dx%d" % (W, TOTAL_H))
img = Image.new("RGBA", (W, TOTAL_H), BG + (255,))
y = 0

# ================= 头图 =================
hb = cover(dds("EraBig/HanEraBig4.dds"), (W, H_HEADER)).filter(ImageFilter.GaussianBlur(2))
hb = Image.alpha_composite(hb, Image.new("RGBA", (W, H_HEADER), (8, 12, 10, 205)))
hb.alpha_composite(grad_h((W, 220), (13, 19, 16, 0), (13, 19, 16, 255)), (0, H_HEADER - 220))
img.alpha_composite(hb, (0, 0))

d = ImageDraw.Draw(img)
d.rectangle([0, 0, W, 3], fill=GOLD)
d.text((W // 2, 150), "大汉帝国", font=F(F_XING, 175), fill=GOLD_HI, anchor="mm")
d.text((W // 2, 302), "刘彻", font=F(F_SONG, 64), fill=GOLD, anchor="mm")
d.line([(W // 2 - 240, 358), (W // 2 + 240, 358)], fill=GOLD + (150,), width=2)
d.text((W // 2, 408), "模 组 更 新 总 览", font=F(F_HEI, 44), fill=TEXT, anchor="mm")
d.text((W // 2, 468), "编年 · 事件 · 宝物 · 爵位 · 都护 · 侯国 · 美术",
       font=F(F_REG, 27), fill=TEXT_DIM, anchor="mm")
y = H_HEADER + 40

# ================= 数据条 =================
STATS = [("11", "汉家纪年"), ("53", "编年事件"), ("10", "秘府宝物"),
         ("23", "军功 / 武功爵"), ("3", "秘府三馆"), ("262", "功勋满值")]
bw = (CW - 16 * 5) // 6
for i, (n_, l_) in enumerate(STATS):
    bx = MARGIN + i * (bw + 16)
    rounded(img, [bx, y, bx + bw, y + 110], 12, PANEL, GOLD + (90,), 2)
    d.text((bx + bw // 2, y + 44), n_, font=F(F_HEI, 46), fill=GOLD_HI, anchor="mm")
    d.text((bx + bw // 2, y + 84), l_, font=F(F_REG, 22), fill=TEXT_DIM, anchor="mm")
y += 140


def section(title, subtitle, ytop, h):
    rounded(img, [MARGIN, ytop, MARGIN + CW, ytop + h], 14, PANEL, GOLD + (70,), 2)
    d.rectangle([MARGIN, ytop, MARGIN + 6, ytop + 44], fill=GOLD)
    d.text((MARGIN + 24, ytop + 12), title, font=F(F_SONG, 34), fill=GOLD_HI)
    if subtitle:
        tw = d.textlength(title, font=F(F_SONG, 34))
        d.text((MARGIN + 24 + tw + 22, ytop + 20), subtitle, font=F(F_REG, 22), fill=TEXT_DIM)
    d.line([(MARGIN + 16, ytop + 50), (MARGIN + CW - 16, ytop + 50)], fill=GOLD + (80,), width=1)


# ================= 编年 =================
section("编 年", "十一纪年 · 由功勋推进", y, H_ERA)
iy = y + 72
node = (CW - 120) / (len(ERAS) - 1)
ly = iy + 88
d.line([(MARGIN + 60, ly), (MARGIN + CW - 60, ly)], fill=GOLD + (110,), width=3)
for i, (nm, th) in enumerate(zip(ERAS, TH)):
    nx = MARGIN + 60 + i * node
    cur = (i == 0)
    rr = 12 if cur else 8
    d.ellipse([nx - rr, ly - rr, nx + rr, ly + rr],
              fill=GOLD_HI if cur else PANEL2, outline=GOLD, width=2)
    d.text((nx, ly - 42), nm, font=F(F_SONG, 30), fill=GOLD_HI if cur else TEXT, anchor="ms")
    d.text((nx, ly + 26), str(th), font=F(F_REG, 20), fill=TEXT_DIM, anchor="ma")
NOTES = [("功勋即国运", "战功 138 + 勤功 124 = 满值 262；末代「后元」需 208"),
         ("纪年门槛翻倍", "元光 24 · 元朔 42 · 元狩 60 · 元鼎 80 · 元封 102"),
         ("纪事长卷", "事件与升爵按回合入卷，可回看整部国史")]
for i, (t, s) in enumerate(NOTES):
    ny = iy + 190 + i * 56
    d.ellipse([MARGIN + 60, ny + 8, MARGIN + 72, ny + 20], fill=JADE)
    d.text((MARGIN + 92, ny), t, font=F(F_HEI, 26), fill=TEXT)
    d.text((MARGIN + 92 + 215, ny + 3), s, font=F(F_REG, 24), fill=TEXT_DIM)
y += H_ERA + GAP

# ================= 事件 =================
section("事 件", "五十三首汉魏诗篇 · 甲乙两择", y, H_EVT)
iy = y + 72
cols, gap = 4, 20
ew = (CW - 64 - gap * (cols - 1)) // cols
eh = 176
for i, eid in enumerate(EVT[:cols]):
    ex = MARGIN + 32 + i * (ew + gap)
    img.alpha_composite(contain(dds("Events/Han_Evt_%s.dds" % eid), (ew, eh), (10, 14, 12, 255)),
                        (ex, iy))
    d.rectangle([ex, iy, ex + ew, iy + eh], outline=GOLD + (120,), width=1)
    d.text((ex + ew // 2, iy + eh + 26), evt(eid, "TITLE"), font=F(F_SONG, 27),
           fill=GOLD_HI, anchor="ma")
    d.text((ex + ew // 2, iy + eh + 62), "「%s」" % evt(eid, "POEMNAME"),
           font=F(F_REG, 21), fill=TEXT_DIM, anchor="ma")
LINES = ["每首事件配一幅汉代画卷；诗句取自《大风歌》《古诗十九首》等原作，并标注出处。",
         "达成条件由纪年与史实共同判定，卡片上直接标出「条件 · 从哪个纪年开始判定」。",
         "甲乙两择各有产出；提前达成额外 +1 事功，并在纪事长卷留下记录。"]
for i, s in enumerate(LINES):
    d.text((MARGIN + 32, iy + eh + 100 + i * 38), "· " + s, font=F(F_REG, 23), fill=TEXT_DIM)
y += H_EVT + GAP

# ================= 宝物 =================
section("宝 物", "十件国宝 · 秘府三馆 · 走真杰作", y, H_TREASURE)
iy = y + 72
hw = (CW - 64 - 40) // 3
hh = int(hw * 384 / 768)
for i, (fn, hn, theme, slots) in enumerate(HOUSES):
    hx = MARGIN + 32 + i * (hw + 20)
    img.alpha_composite(contain(dds("Mifu/" + fn), (hw, hh), (10, 14, 12, 255)), (hx, iy))
    d.rectangle([hx, iy, hx + hw, iy + hh], outline=GOLD + (130,), width=2)
    bar_h = 76
    img.alpha_composite(Image.new("RGBA", (hw, bar_h), (6, 10, 8, 238)),
                        (hx, iy + hh - bar_h))
    d.line([(hx, iy + hh - bar_h), (hx + hw, iy + hh - bar_h)], fill=GOLD + (120,), width=1)
    d.text((hx + 18, iy + hh - bar_h + 12), hn, font=F(F_SONG, 30), fill=GOLD_HI)
    d.text((hx + hw - 18, iy + hh - bar_h + 18), "%d 槽" % slots,
           font=F(F_REG, 22), fill=TEXT_DIM, anchor="ra")
    d.text((hx + 18, iy + hh - bar_h + 46), theme, font=F(F_REG, 22), fill=TEXT)

ty = iy + hh + 34
cols, gap = 5, 18
tw = (CW - 64 - gap * (cols - 1)) // cols
th = int(tw * 575 / 448)                    # 竖版 448×575 原比例
LABEL_H = 74
for i, (fn, zh, house) in enumerate(TREASURES):
    cx = MARGIN + 32 + (i % cols) * (tw + gap)
    cy = ty + (i // cols) * (th + LABEL_H + 16)
    # 竖版大图（深底），与海报深色底自然衔接
    img.alpha_composite(contain(dds("Treasures/Han_Treasure_%s.dds" % fn),
                                (tw, th), (8, 12, 10, 255)), (cx, cy))
    d.rectangle([cx, cy, cx + tw, cy + th], outline=GOLD + (95,), width=1)
    # 名称写在图外下方（不压器物），底色与板块一致
    d.text((cx + tw // 2, cy + th + 10), zh, font=F(F_SONG, 25),
           fill=GOLD_HI, anchor="ma")
    d.text((cx + tw // 2, cy + th + 42), house, font=F(F_REG, 19),
           fill=TEXT_DIM, anchor="ma")

TN = [("汉室三宝", "斩蛇剑 · 王莽头 · 受命于天", "+4 文化"),
      ("武帝开边", "苏武节 · 铜虎符 · 祭天金人 · 泗水鼎", "+3 文化（同代）"),
      ("器用之美", "素纱襌衣 · 长信灯 · 玉匣金缕", "+3 文化（异代）")]
nb = ty + 2 * (th + LABEL_H + 16) + 18
d.line([(MARGIN + 32, nb - 12), (MARGIN + CW - 32, nb - 12)], fill=GOLD + (70,), width=1)
for i, (t, items, bonus) in enumerate(TN):
    nx = MARGIN + 32 + i * ((CW - 64) // 3)
    d.text((nx, nb), t, font=F(F_HEI, 25), fill=GOLD)
    d.text((nx, nb + 34), items, font=F(F_REG, 20), fill=TEXT_DIM)
    d.text((nx, nb + 64), bonus, font=F(F_REG, 20), fill=JADE)
y += H_TREASURE + GAP

# ================= 爵位 =================
section("爵 位", "军功爵 12 级 · 武功爵 11 级 · 顶点同归列侯", y, H_MERIT)
iy = y + 72


def chips(names, top, label, color):
    d.text((MARGIN + 32, top), label, font=F(F_HEI, 26), fill=color)
    x0 = MARGIN + 32
    yy = top + 42
    x = x0
    for n in names:
        f = F(F_SONG, 24)
        wdt = d.textlength(n, font=f) + 26
        if x + wdt > MARGIN + CW - 32:
            x = x0
            yy += 46
        rounded(img, [x, yy, x + wdt, yy + 40], 8, PANEL2, color + (120,), 1)
        d.text((x + 13, yy + 8), n, font=f, fill=TEXT)
        x += wdt + 10
    return yy + 40


ny = chips(MIL, iy, "军功爵　依战功逐级晋升", GOLD)
ny = chips(WU, ny + 30, "武功爵　以金购爵，战功冻结", JADE)
d.text((MARGIN + 32, ny + 28),
       "军功爵 11 级「大庶长」或 武功爵 11 级「军卫」，任一达到即可册封。",
       font=F(F_REG, 22), fill=TEXT_DIM)
d.text((MARGIN + 32, ny + 58),
       "封侯后晋为「列侯」并建侯国——第 12 级只由册封获得，练不出也买不到。"
       "七级「千夫」可折算为军功爵大夫，仅一次。",
       font=F(F_REG, 22), fill=TEXT_DIM)
y += H_MERIT + GAP

# ================= 都护 · 侯国 =================
section("都 护 · 侯 国", "西域都护府 · 汉家封国", y, H_DUHU)
iy = y + 78

# 徽记：Han_DuhuMark 是 45×180 竖排 4 帧，取第一帧
try:
    strip = dds("Duhu/Han_DuhuMark.dds")
    badge = strip.crop((0, 0, 45, 45)).resize((96, 96), Image.LANCZOS)
    img.alpha_composite(badge, (MARGIN + 32, iy))
    d.rectangle([MARGIN + 32, iy, MARGIN + 32 + 96, iy + 96], outline=GOLD + (100,), width=1)
except Exception as e:
    print("都护徽记跳过:", e)

DUHU = [("西域都护府", "手动建造的独特建筑，管辖 8 格内的城邦"),
        ("徽记随旗", "徽章自动贴合城旗宽度，神系与宗教图标出现时同步外移"),
        ("侯国", "列侯可分封侯国，随地形取九种地域画卷")]
for i, (t, s) in enumerate(DUHU):
    ly = iy + 2 + i * 68
    d.text((MARGIN + 152, ly), t, font=F(F_HEI, 27), fill=GOLD_HI)
    d.text((MARGIN + 152, ly + 36), s, font=F(F_REG, 22), fill=TEXT_DIM)

HOU = ["Han_Scene_Grass.dds", "Han_Scene_Mtn.dds", "Han_Scene_Desert.dds"]
sw = 172
for i, fn in enumerate(HOU):
    try:
        im = contain(dds("Hou/" + fn), (sw, sw), (10, 14, 12, 255))
        px = MARGIN + CW - 32 - (len(HOU) - i) * (sw + 12) + 12
        img.alpha_composite(im, (px, iy))
        d.rectangle([px, iy, px + sw, iy + sw], outline=GOLD + (100,), width=1)
    except Exception as e:
        print("侯国场景跳过:", e)
y += H_DUHU + GAP

# ================= 美术 · 新旧对比 =================
section("美 术 · 新 旧 对 比", "左为 V8.3　右为当前", y, H_CMP)
iy = y + 74

CMPD = r"E:\CIV5MOD\.tmp\poster\cmp"


def cmp_img(name):
    p2 = os.path.join(CMPD, name + ".png")
    return Image.open(p2).convert("RGBA") if os.path.isfile(p2) else None


def pair(old_name, new_name, box, label, x0, ytop, arrow_gap=56):
    """一对：旧 → 新。返回整对占用的宽度"""
    ow, oh = box
    for i, nm in enumerate((old_name, new_name)):
        im = cmp_img(nm)
        bx = x0 + i * (ow + arrow_gap)
        if im is not None:
            img.alpha_composite(contain(im, (ow, oh), (10, 14, 12, 255)), (bx, ytop))
        d.rectangle([bx, ytop, bx + ow, ytop + oh], outline=GOLD + (110,), width=1)
        d.text((bx + 7, ytop + 5), "旧" if i == 0 else "新", font=F(F_HEI, 19),
               fill=(240, 130, 100) if i == 0 else JADE)
    ax = x0 + ow + 12
    d.text((ax, ytop + oh // 2 - 20), "→", font=F(F_HEI, 34), fill=GOLD)
    d.text((x0, ytop + oh + 8), label, font=F(F_REG, 21), fill=TEXT_DIM)
    return ow * 2 + arrow_gap


# ① 领袖外交屏
pair("leader_old", "leader_new", (600, 338),
     "领袖外交屏　军阵前改为殿内实景", MARGIN + 32, iy)
row1 = 338 + 40

# ② 文明选择地图 与 黎明时代
gy = iy + row1 + 10
H2 = 240                                    # 两对统一高度
mw = int(H2 * 360 / 412)                    # 地图按原比例 360:412
dw = int(H2 * 1024 / 768)                   # DoM 按原比例 1024:768
w_map = pair("map_old", "map_new", (mw, H2), "文明选择地图　英文字样改为朱印篆书", MARGIN + 32, gy)
pair("dom_old", "dom_new", (dw, H2),
     "黎明时代　重绘领袖与地图", MARGIN + 32 + w_map + 70, gy)
row2 = H2 + 40

# ③ 图标图集（单位 / 建筑 / 晋升都在这张图集里）
ay = gy + row2 + 10
# 单位 / 建筑 / 改良：逐项演进（V8.3 只有 4×4=16 格，idx>=16 的图标当时未推出）
ICONF = os.path.join(CMPD, "icon_evolve.png")
if os.path.isfile(ICONF):
    ie = Image.open(ICONF).convert("RGBA")
    avail_w = CW - 64
    avail_h = H_CMP - (ay - y) - 70
    sc = min(avail_w / ie.size[0], avail_h / ie.size[1], 1.0)
    iw, ih = int(ie.size[0] * sc), int(ie.size[1] * sc)
    ie = ie.resize((iw, ih), Image.LANCZOS)
    img.alpha_composite(ie, (MARGIN + 32, ay))
    d.rectangle([MARGIN + 32, ay, MARGIN + 32 + iw, ay + ih],
                outline=GOLD + (100,), width=1)
    d.text((MARGIN + 32, ay + ih + 12),
           "单位 / 建筑 / 改良图标逐项演进　V8.3 图集为 4×4 共 16 格，标「未推出」者当时尚无",
           font=F(F_REG, 20), fill=TEXT_DIM)
    # 右侧说明，填充横向空白
    tx = MARGIN + 32 + iw + 52
    tw_avail = MARGIN + CW - 32 - tx
    d.text((tx, ay - 6), "画 风 演 进", font=F(F_SONG, 32), fill=GOLD_HI)
    d.line([(tx, ay + 40), (tx + min(360, tw_avail), ay + 40)],
           fill=GOLD + (110,), width=1)

    BLOCKS = [
        ("V8.3 时期", ["照片写实拼贴，光源与透视不统一；",
                       "部分建筑为透视异形，且有空白格。"]),
        ("当前版本", ["工笔重彩，统一正光与暖色基调；",
                      "圆盘直径一律占格 2/3，留白 1/6。"]),
        ("数量变化", ["V8.3：16 格（单位 7 · 建筑 3 · 改良 1）",
                      "当前：22 格（新增三馆、四学、驿站、堡垒）"]),
    ]
    ly = ay + 66
    for tag, lines_ in BLOCKS:
        d.text((tx, ly), tag, font=F(F_HEI, 23), fill=JADE)
        ly += 34
        for ln_ in lines_:
            d.text((tx + 14, ly), "· " + ln_, font=F(F_REG, 21), fill=TEXT_DIM)
            ly += 32
        ly += 22

    # 底部结论
    d.line([(tx, ly + 4), (tx + min(360, tw_avail), ly + 4)],
           fill=GOLD + (80,), width=1)
    d.text((tx, ly + 20), "统一圆盘与光源后，", font=F(F_REG, 21), fill=TEXT)
    d.text((tx, ly + 52), "各单位与建筑在小尺寸下仍可辨识。",
           font=F(F_REG, 21), fill=TEXT)
else:
    d.text((MARGIN + 32, ay), "（对比图缺失）", font=F(F_REG, 22), fill=TEXT_DIM)

y += H_CMP + GAP

# ================= 美术 =================
section("美 术", "全部素材出自本模组", y, H_ART)
iy = y + 78

ART_ROWS = [("图标图集", "6 档  32 / 45 / 64 / 80 / 128 / 256", cnt(ICONS)),
            ("宝物插画", "大图 448×575　小图 170×120（与控件 1:1）", cnt(os.path.join(ART, "Treasures"))),
            ("事件画卷", "440×176，与卡片图区同尺寸", cnt(os.path.join(ART, "Events"))),
            ("纪年画像", "大图 924×394　小图 80×34", cnt(os.path.join(ART, "EraBig"))),
            ("功勋条目", "440×176，十条功勋各有专属画面", cnt(os.path.join(ART, "Merits"))),
            ("侯国地域", "256×256，按地形取九种场景", cnt(os.path.join(ART, "Hou")))]
col_w = (CW - 64 - 40) // 3
for i, (t, spec, n) in enumerate(ART_ROWS):
    cx = MARGIN + 32 + (i % 3) * (col_w + 20)
    cy = iy + (i // 3) * 96
    d.text((cx, cy), t, font=F(F_HEI, 26), fill=GOLD_HI)
    d.text((cx + 152, cy + 4), "%d 张" % n, font=F(F_HEI, 24), fill=JADE)
    d.text((cx, cy + 38), spec, font=F(F_REG, 20), fill=TEXT_DIM)

try:
    atlas = Image.open(os.path.join(ICONS, "Han_IconAtlas256.dds")).convert("RGBA")
    sx = MARGIN + CW - 32 - 3 * (120 + 16) + 16
    sy = iy + 158
    for i, idx in enumerate((20, 21, 22)):
        r_, c_ = idx // 8, idx % 8
        cellimg = atlas.crop((c_ * 256, r_ * 256, (c_ + 1) * 256, (r_ + 1) * 256))
        img.alpha_composite(cellimg.resize((120, 120), Image.LANCZOS), (sx + i * (120 + 16), sy))
    # 标签放图标**下方**右对齐：上方与「侯国地域」一行同高会重叠
    d.text((sx + 3 * (120 + 16) - 16, sy + 124), "秘府三馆图标 · 图集 20/21/22 格",
           font=F(F_REG, 19), fill=TEXT_DIM, anchor="ra")
except Exception as e:
    print("图集抽样跳过:", e)
d.text((MARGIN + 32, iy + 232),
       "所有 DDS 均为 BGRA32 + 完整 mip 链；图标圆盘直径取格子的 2/3，与既有图标同规范。",
       font=F(F_REG, 21), fill=TEXT_DIM)
y += H_ART + GAP

# ================= 页脚 =================
d.line([(MARGIN, y + 6), (MARGIN + CW, y + 6)], fill=GOLD + (90,), width=1)
d.text((MARGIN, y + 30), "大汉帝国 · 刘彻　|　Civ5 Mod　|　2026.12",
       font=F(F_REG, 24), fill=TEXT_DIM)
d.text((MARGIN + CW, y + 30), "图文素材均取自模组内部资源",
       font=F(F_REG, 22), fill=TEXT_DIM, anchor="ra")

# 外框：细金线
d.rounded_rectangle([26, 26, W - 26, TOTAL_H - 26], radius=6,
                    outline=(201, 169, 97, 90), width=2)

out = os.path.join(OUT, "han_poster.png")
img.convert("RGB").save(out, quality=96)
print("\n海报：%s" % out)
print("尺寸 %dx%d  %.1f MB" % (img.size[0], img.size[1], os.path.getsize(out) / 1048576))

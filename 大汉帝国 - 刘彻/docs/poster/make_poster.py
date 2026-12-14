# -*- coding: utf-8 -*-
"""大汉帝国 · 模组更新总览海报（v4）

   v3 → v4 更新（2026-12-14）：
      ① 功勋满值 262 → 268.5（SVC_EVENT points 1→0.5、cap 53）
      ② 都护府辖区 8 格 → 10 格（赞助政策各 +1）
      ③ 新增「字形」区块：ch41~52 十二枚内容词字体图标
      ④ 数据条把「秘府三馆」换成「内容词字形 12」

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

# Web 落地页风格：近乎纯黑、无卡片、只靠留白与 hairline 分区
BG = (10, 11, 13)           # 页面底
PANEL = (18, 19, 23)        # 极少数需要抬升的地方
PANEL2 = (26, 27, 32)
HAIR = (38, 40, 47)         # 1px 分隔线
GOLD = (200, 172, 112)      # 强调字
GOLD_HI = (240, 228, 198)
CRIMSON = (172, 62, 46)
CRIMSON_HI = (216, 100, 80)
# 辅色：只用于极细的分隔与标记，不做大色块
JADE = (120, 152, 132)
JADE_HI = (156, 190, 168)
AZURE = (116, 138, 156)
AZURE_HI = (150, 172, 190)
UMBER = (154, 122, 88)
TEXT = (238, 234, 226)
TEXT_DIM = (146, 144, 140)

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
    """竖直渐变；c0/c1 为 RGB 或 RGBA（4 元时 alpha 也插值）"""
    w, h = size
    c0 = tuple(c0) + ((255,) if len(c0) == 3 else ())
    c1 = tuple(c1) + ((255,) if len(c1) == 3 else ())
    g = Image.new("RGBA", (1, h))
    px = g.load()
    for y in range(h):
        t = y / max(1, h - 1)
        px[0, y] = tuple(int(c0[i] + (c1[i] - c0[i]) * t) for i in range(4))
    return g.resize((w, h), Image.BILINEAR)


def seal(text, size=190, angle=-8, fill=CRIMSON, edge=CRIMSON_HI):
    """朱印：圆角方章 + 象牙字，轻微倾斜，边角做磨损"""
    s = size
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im)
    dr.rounded_rectangle([2, 2, s - 2, s - 2], radius=int(s * 0.10),
                         fill=fill + (255,), outline=edge + (255,), width=3)
    dr.rounded_rectangle([10, 10, s - 10, s - 10], radius=int(s * 0.07),
                         outline=(255, 245, 228, 90), width=2)
    f = F(F_SONG, int(s * 0.42))
    dr.text((s // 2, s // 2 - 2), text, font=f, fill=(255, 246, 232, 245), anchor="mm")
    im = im.rotate(angle, resample=Image.BICUBIC, expand=False)
    # 边缘磨损：随机挖掉少量像素
    import random
    random.seed(7)
    px = im.load()
    for _ in range(int(s * s * 0.012)):
        x, y = random.randrange(s), random.randrange(s)
        if px[x, y][3] > 0:
            px[x, y] = (0, 0, 0, 0)
    return im


def badge(text, xy, color=CRIMSON, fs=18, fg=(255, 246, 232)):
    """小标签：如「新」"""
    f = F(F_HEI, fs)
    tw = d.textlength(text, font=f)
    x, y = xy
    rounded(img, [x, y, x + tw + 18, y + fs + 12], 6, color + (240,), None, 0)
    d.text((x + 9, y + 4), text, font=f, fill=fg + (255,))
    return tw + 18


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
H_HERO = 660
H_STATS = 150
H_NEW = 392
H_ERA = 456
H_EVT = 506
H_TREASURE = 1446
H_MERIT = 422
H_GLYPH = 486
H_DUHU = 346
H_CMP = 1626
H_ART = 426
H_FOOT = 140
GAP = 58

TOTAL_H = (H_HERO + 44 + 118 + 44 + H_NEW + H_ERA + H_EVT + H_TREASURE + H_MERIT
           + H_GLYPH + H_DUHU + H_CMP + H_ART + H_FOOT + GAP * 9 + 16)

print("画布 %dx%d" % (W, TOTAL_H))
img = Image.new("RGBA", (W, TOTAL_H), BG + (255,))
y = 0

# ================= Hero：左对齐，整幅出血 =================
hb = cover(dds("EraBig/HanEraBig4.dds"), (W, H_HERO)).filter(ImageFilter.GaussianBlur(1.5))
# 左侧压暗，右侧留出画面；自下而上渐隐
hb = Image.alpha_composite(hb, Image.new("RGBA", (W, H_HERO), (8, 9, 12, 175)))
lg = Image.new("RGBA", (W, H_HERO), (0, 0, 0, 0))
ld = ImageDraw.Draw(lg)
for gx in range(0, int(W * 0.62)):
    a = int(190 * (1 - gx / (W * 0.62)) ** 0.7)
    ld.rectangle([gx, 0, gx + 1, H_HERO], fill=(8, 9, 12, a))
hb = Image.alpha_composite(hb, lg)
hb.alpha_composite(grad_h((W, 260), BG + (0,), BG + (255,)), (0, H_HERO - 260))
img.alpha_composite(hb, (0, 0))

d = ImageDraw.Draw(img)

# 顶部导航式的极细线
d.rectangle([0, 0, W, 1], fill=HAIR + (255,))

hx = MARGIN
d.text((hx, 118), "CIVILIZATION V  ·  MOD", font=F(F_HEI, 20), fill=TEXT_DIM)

d.text((hx - 6, 168), "大汉帝国", font=F(F_XING, 168), fill=GOLD_HI)
d.text((hx, 358), "刘彻　·　汉家天下", font=F(F_SONG, 46), fill=GOLD + (225,))

# V10 pill
pw = d.textlength("V10 更新总览", font=F(F_HEI, 24)) + 40
rounded(img, [hx, 430, hx + pw, 430 + 46], 23, CRIMSON + (44,), CRIMSON + (170,), 1)
d.ellipse([hx + 16, 430 + 21, hx + 24, 430 + 29], fill=CRIMSON_HI)
d.text((hx + 32, 430 + 12), "V10 更新总览", font=F(F_HEI, 24), fill=CRIMSON_HI)

# meta 行
d.text((hx, 512), "编年 · 事件 · 宝物 · 爵位 · 字形 · 都护 · 侯国 · 美术",
       font=F(F_REG, 24), fill=TEXT_DIM)
d.text((hx, 552), "2026.12", font=F(F_REG, 22), fill=HAIR + (255,))

# 右下角朱印（唯一的中国元素点）
img.alpha_composite(seal("V10", 116, -8), (W - MARGIN - 116, H_HERO - 236))

y = H_HERO + 44

# ================= 数据：横排 + 竖线分隔（无卡片） =================
STATS = [("11", "汉家纪年"), ("53", "编年事件"), ("10", "秘府宝物"),
         ("23", "军功 / 武功爵"), ("12", "内容词字形"), ("268.5", "功勋满值")]
seg = CW // 6
for i, (n_, l_) in enumerate(STATS):
    bx = MARGIN + i * seg
    if i:
        d.line([(bx - 18, y + 6), (bx - 18, y + 78)], fill=HAIR + (255,), width=1)
    d.text((bx, y), n_, font=F(F_HEI, 52), fill=TEXT)
    d.text((bx + 2, y + 64), l_, font=F(F_REG, 21), fill=TEXT_DIM)
y += 118
d.line([(MARGIN, y), (MARGIN + CW, y)], fill=HAIR + (255,), width=1)
y += 44


_sec_no = [0]


def section(title, subtitle, ytop, h, color=GOLD, new=False):
    """Web 式小节头：序号 + 标题 + 右侧 hairline，无卡片背景"""
    _sec_no[0] += 1
    # 序号
    d.text((MARGIN, ytop + 6), "%02d" % _sec_no[0], font=F(F_HEI, 19), fill=color)
    # 标题
    d.text((MARGIN + 42, ytop - 4), title, font=F(F_SONG, 38), fill=TEXT)
    tw = d.textlength(title, font=F(F_SONG, 38))
    # 标题右侧延伸的 hairline
    lx = MARGIN + 42 + tw + 26
    d.line([(lx, ytop + 22), (MARGIN + CW, ytop + 22)], fill=HAIR + (255,), width=1)
    # 副标题
    if subtitle:
        d.text((MARGIN + 42, ytop + 46), subtitle, font=F(F_REG, 21), fill=TEXT_DIM)
        if new:
            badge("V10 新增", (MARGIN + 42 +
                              d.textlength(subtitle, font=F(F_REG, 21)) + 16, ytop + 44))


# ================= V8.3 → V10 新增系统 =================
section("V 8 . 3 　→　 V 1 0", "本次新增的七套系统", y, H_NEW, GOLD)
iy = y + 96

# 全部由 V8.3 之后新增的 UI / SQL 文件核实
NEWS = [
    ("编年系统", "十一纪年 · 时间轴 HUD · 纪年政策四槽 · 改元弹窗", False),
    ("编年事件", "五十三首汉魏诗篇 · 甲乙二择 · 达成即锁定 · 长卷留档", False),
    ("爵位系统", "军功爵 12 级 · 武功爵 11 级 · 四项计功 · 三阶结构", False),
    ("封侯系统", "侯位名册 · 择地册封 · 九种地域侯国画卷", False),
    ("都护府", "藩属与属国 · 按份结算 · 城防加成 · 白玉朱砂徽印", False),
    ("秘府宝物", "三馆十件 · 走真杰作 · 同代 / 异代主题加成", False),
    ("大汉总览", "五页签聚合：爵位 · 功勋 · 宝物 · 都护 · 侯国", False),
    ("内容词字形", "十二枚字体图标 · 面板与 tooltip 内嵌", True),
]
NGAP = 64
NCW = (CW - NGAP) // 2
for i, (tag, desc, isnew) in enumerate(NEWS):
    col, row = i % 2, i // 2
    nx = MARGIN + col * (NCW + NGAP)
    ny = iy + row * 74
    # 系统名 + 可选新标
    d.text((nx, ny), tag, font=F(F_HEI, 25), fill=TEXT)
    if isnew:
        tw = d.textlength(tag, font=F(F_HEI, 25))
        badge("V10 新增", (nx + tw + 12, ny + 1), CRIMSON, 15)
    d.text((nx, ny + 34), desc, font=F(F_REG, 19), fill=TEXT_DIM)
    d.line([(nx, ny + 66), (nx + NCW, ny + 66)], fill=HAIR + (255,), width=1)
y += H_NEW + GAP


# ================= 编年 =================
section("编 年", "十一纪年 · 由功勋推进", y, H_ERA)
iy = y + 98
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
NOTES = [("功勋即国运", "战功 138 + 事功 130.5 = 满值 268.5；末代「后元」需 208"),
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
iy = y + 98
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
iy = y + 98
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
iy = y + 98


CHIP_H = 40
CHIP_GAP = 10


def chip_row(names, x0, ytop, color, fs=24):
    """横排一排爵名胶囊，返回该排右缘 x"""
    f = F(F_SONG, fs)
    x = x0
    for n in names:
        wdt = d.textlength(n, font=f) + 26
        rounded(img, [x, ytop, x + wdt, ytop + CHIP_H], 8, PANEL2, color + (120,), 1)
        d.text((x + 13, ytop + 8), n, font=f, fill=TEXT)
        x += wdt + CHIP_GAP
    return x - CHIP_GAP


# 两条路线各 11 级，第 12 级「列侯」由两路共同汇入
MIL_MAIN, WU_MAIN = MIL[:11], WU[:11]
ROWX = MARGIN + 32

d.text((ROWX, iy), "军功爵　依战功逐级晋升", font=F(F_HEI, 26), fill=GOLD)
yM = iy + 38
endM = chip_row(MIL_MAIN, ROWX, yM, GOLD)

d.text((ROWX, yM + CHIP_H + 16), "武功爵　以金购爵，战功冻结", font=F(F_HEI, 26), fill=JADE)
yW = yM + CHIP_H + 54
endW = chip_row(WU_MAIN, ROWX, yW, JADE)

# ---- 汇流：两排箭头向内收拢到同一个「列侯」结点 ----
AX = MARGIN + CW - 336          # 汇流竖线
BX = MARGIN + CW - 246          # 列侯结点左缘
cyM, cyW = yM + CHIP_H // 2, yW + CHIP_H // 2
cy = (cyM + cyW) // 2
BW, BH = 206, 86
bx0, by0 = BX, cy - BH // 2

arr = GOLD + (170,)
d.line([(endM + 14, cyM), (AX, cyM)], fill=arr, width=2)
d.line([(AX, cyM), (AX, by0 + 22)], fill=arr, width=2)
d.line([(AX, by0 + 22), (bx0, by0 + 22)], fill=arr, width=2)
d.line([(endW + 14, cyW), (AX, cyW)], fill=arr, width=2)
d.line([(AX, cyW), (AX, by0 + BH - 22)], fill=arr, width=2)
d.line([(AX, by0 + BH - 22), (bx0, by0 + BH - 22)], fill=arr, width=2)
for yy_ in (by0 + 22, by0 + BH - 22):
    d.polygon([(bx0 - 9, yy_), (bx0 - 1, yy_ - 5), (bx0 - 1, yy_ + 5)], fill=arr)

rounded(img, [bx0, by0, bx0 + BW, by0 + BH], 12, (34, 28, 18), GOLD + (255,), 3)
d.rectangle([bx0 + 3, by0 + 3, bx0 + 7, by0 + BH - 3], fill=GOLD)
d.text((bx0 + 20, by0 + 12), "列侯", font=F(F_SONG, 32), fill=GOLD_HI)
d.text((bx0 + 20, by0 + 58), "第 12 级 · 仅由册封获得", font=F(F_REG, 17), fill=TEXT_DIM)

# 汇流说明
d.text((bx0 + 8, by0 - 28), "两路共同顶点", font=F(F_REG, 18), fill=GOLD + (220,))

ny = yW + CHIP_H
d.text((ROWX, ny + 30),
       "军功爵 11 级「大庶长」或 武功爵 11 级「军卫」，任一达到即可册封。",
       font=F(F_REG, 22), fill=TEXT_DIM)
d.text((ROWX, ny + 62),
       "册封后两条路线同晋「列侯」并建侯国——第 12 级只由册封获得，练不出也买不到。",
       font=F(F_REG, 22), fill=TEXT_DIM)
d.text((ROWX, ny + 94),
       "另：武功爵七级「千夫」可折算为军功爵大夫，仅一次。",
       font=F(F_REG, 22), fill=TEXT_DIM)
y += H_MERIT + GAP

# ================= 字形 =================
section("字 形", "十二枚内容词字体图标 · 正文与 tooltip 内嵌", y, H_GLYPH, new=True)
iy = y + 98

# ch41~52 的十二枚；顺序即图集槽位
GLYPHS = [
    ("DUHU",    "都护府", "白玉印 · 朱砂面"),
    ("VASSAL",  "藩属",   "灰玉座 · 青碧钮"),
    ("SUBJECT", "属国",   "米黄座 · 铜褐钮"),
    ("CHRON",   "编年",   "竹青简牍 · 朱绳"),
    ("WAR",     "战功",   "戈与环首剑"),
    ("SVC",     "事功",   "朱印 · 紫绶"),
    ("HOU",     "侯",     "八角列侯徽章"),
    ("GUARD",   "军卫",   "铁兜鍪 · 红缨"),
    ("MIL",     "军功爵", "青铜虎符"),
    ("WU",      "武功爵", "马蹄金 · 朱绳"),
    ("RELIC",   "宝物",   "朱漆宝箱 · 玉璧"),
    ("RANKED",  "受爵数", "青铜酒爵"),
]
GLYPH_DIR = r"E:\CIV5MOD\.tmp\fonicons\poster_glyphs"

GCOLS = 6
GCELL = (CW - 48) // GCOLS
GROW = 152
GSIZE = 74
for gi_, (tag, cn, desc) in enumerate(GLYPHS):
    col, row = gi_ % GCOLS, gi_ // GCOLS
    cx = MARGIN + 24 + col * GCELL
    cy = iy + row * GROW
    gp = os.path.join(GLYPH_DIR, tag + ".png")
    if os.path.isfile(gp):
        gimg = Image.open(gp).convert("RGBA")
        gbb = gimg.getbbox()
        if gbb:
            gimg = gimg.crop(gbb)
        gk = (GSIZE - 4) / max(gimg.size)
        gimg = gimg.resize((max(1, round(gimg.width * gk)),
                            max(1, round(gimg.height * gk))), Image.LANCZOS)
        gbox = Image.new("RGBA", (GSIZE, GSIZE), (0, 0, 0, 0))
        gbox.alpha_composite(gimg, ((GSIZE - gimg.width) // 2,
                                    (GSIZE - gimg.height) // 2))
        img.alpha_composite(gbox, (cx + GCELL // 2 - GSIZE // 2, cy))
    d.text((cx + GCELL // 2, cy + GSIZE + 22), cn, font=F(F_SONG, 24),
           fill=GOLD_HI, anchor="mm")
    d.text((cx + GCELL // 2, cy + GSIZE + 52), desc, font=F(F_REG, 17),
           fill=TEXT_DIM, anchor="mm")

d.text((MARGIN + 30, iy + 2 * GROW + 18),
       "图集 FontIcons_Han.dds 共 121 格（22×22）：ch1~17 普通晋升、ch18~40 爵位晋升、ch41~52 即上列十二枚。",
       font=F(F_REG, 20), fill=TEXT_DIM)
d.text((MARGIN + 30, iy + 2 * GROW + 46),
       "用途：面板标题、HUD 底栏、tooltip 内嵌；此前这些词只能写纯文字或借用语义不符的原版图标。",
       font=F(F_REG, 20), fill=TEXT_DIM)
y += H_GLYPH + GAP

# ================= 都护 · 侯国 =================
section("都 护 · 侯 国", "西域都护府 · 汉家封国", y, H_DUHU)
iy = y + 98

# 徽记：Han_DuhuMark 是 45×180 竖排 4 帧，取第一帧
try:
    strip = dds("Duhu/Han_DuhuMark.dds")
    badge = strip.crop((0, 0, 45, 45)).resize((96, 96), Image.LANCZOS)
    img.alpha_composite(badge, (MARGIN + 32, iy))
    d.rectangle([MARGIN + 32, iy, MARGIN + 32 + 96, iy + 96], outline=GOLD + (100,), width=1)
except Exception as e:
    print("都护徽记跳过:", e)

DUHU = [("西域都护府", "手动建造的独特建筑，管辖 10 格内的城邦（赞助政策各 +1）"),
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
iy = y + 98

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
iy = y + 98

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
d.line([(MARGIN, y + 8), (MARGIN + CW, y + 8)], fill=HAIR + (255,), width=1)
d.text((MARGIN, y + 34), "大汉帝国 · 刘彻", font=F(F_REG, 23), fill=TEXT_DIM)
d.text((MARGIN + 240, y + 32), "V10", font=F(F_HEI, 25), fill=CRIMSON_HI)
d.text((MARGIN + 300, y + 34), "2026.12", font=F(F_REG, 23), fill=TEXT_DIM)
d.text((MARGIN + CW, y + 34), "图文素材均取自模组内部资源",
       font=F(F_REG, 21), fill=TEXT_DIM, anchor="ra")

# 无外框：现代版不做装饰画框

out = os.path.join(OUT, "han_poster.png")
img.convert("RGB").save(out, quality=96)
print("\n海报：%s" % out)
print("尺寸 %dx%d  %.1f MB" % (img.size[0], img.size[1], os.path.getsize(out) / 1048576))

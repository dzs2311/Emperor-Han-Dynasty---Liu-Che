# -*- coding: utf-8 -*-
"""Generate inline-friendly SVG charts for the Han battle report."""
import json, os, math

BASE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(BASE)
OUT = os.path.join(ROOT, "images")
os.makedirs(OUT, exist_ok=True)
with open(os.path.join(ROOT, "data", "report_data.json"), encoding="utf-8") as f:
    REP = json.load(f)

MAJORS = REP["majors"]
DS = REP["datasets"]

PAL = {0: "#ef5a4a", 1: "#e6dfd1", 2: "#c98a3c", 3: "#f39c3d", 4: "#a48ec0", 5: "#4cba7e",
       6: "#e2c04a", 7: "#d06bb4", 8: "#6aa8e8", 9: "#a9cef0", 10: "#b690dc", 11: "#b3c27a"}
BG = "#11141a"
GOLD = "#d4af5c"
CREAM = "#ece3cf"
MUTED = "#8e887b"
GRID = "#252a33"
FONT = "'Microsoft YaHei','PingFang SC','Noto Sans SC',sans-serif"


def year_label(turn, short=False):
    if turn <= 50:
        return f"前{4000 - 70 * turn}"
    y = (turn - 50) * 25 - 500
    if y <= 0:
        return "公元1" if y == 0 else f"前{-y}"
    return f"公元{y}"


def series(pid, name):
    return [(int(t), int(v)) for t, v in DS[str(pid)][name]]


def esc(s):
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def score_trend():
    W, H = 1180, 640
    L, R, T, B = 72, 150, 64, 170
    pw, ph = W - L - R, H - T - B
    all_scores = [v for pid in range(12) for t, v in series(pid, "REPLAYDATASET_SCORE")]
    ymax = 2800
    xmax = 109

    def X(t):
        return L + pw * t / xmax

    def Y(v):
        return T + ph * (1 - v / ymax)

    p = []
    p.append(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" role="img" aria-label="列国积分走势">')
    p.append(f'<rect width="{W}" height="{H}" fill="{BG}"/>')
    p.append(f'<text x="{L}" y="38" font-family="{FONT}" font-size="22" font-weight="700" fill="{CREAM}">列国积分走势</text>')
    p.append(f'<text x="{L+178}" y="38" font-family="{FONT}" font-size="13" fill="{MUTED}">第0–109回合 · 存档回放数据集</text>')
    # grid + y labels
    for i in range(0, 7):
        v = ymax * i / 6
        y = Y(v)
        p.append(f'<line x1="{L}" y1="{y:.1f}" x2="{L+pw}" y2="{y:.1f}" stroke="{GRID}" stroke-width="1"/>')
        p.append(f'<text x="{L-10}" y="{y+4:.1f}" text-anchor="end" font-family="{FONT}" font-size="12" fill="{MUTED}">{int(v)}</text>')
    # x ticks
    for t in [0, 25, 50, 70, 90, 109]:
        x = X(t)
        p.append(f'<line x1="{x:.1f}" y1="{T}" x2="{x:.1f}" y2="{T+ph}" stroke="{GRID}" stroke-width="1" stroke-dasharray="2 5"/>')
        p.append(f'<text x="{x:.1f}" y="{T+ph+22}" text-anchor="middle" font-family="{FONT}" font-size="12" fill="{MUTED}">{year_label(t)}</text>')
        p.append(f'<text x="{x:.1f}" y="{T+ph+38}" text-anchor="middle" font-family="{FONT}" font-size="11" fill="#6f6a60">T{t}</text>')
    # series
    for pid in range(12):
        s = series(pid, "REPLAYDATASET_SCORE")
        pts = " ".join(f"{X(t):.1f},{Y(v):.1f}" for t, v in s)
        w = 3.6 if pid == 0 else 1.6
        op = 1 if pid == 0 else 0.78
        p.append(f'<polyline points="{pts}" fill="none" stroke="{PAL[pid]}" stroke-width="{w}" opacity="{op}" stroke-linejoin="round" stroke-linecap="round"/>')
    # end marker and label for Han only (rival labels would overlap at the right edge)
    s = series(0, "REPLAYDATASET_SCORE")
    t, v = s[-1]
    p.append(f'<circle cx="{X(t):.1f}" cy="{Y(v):.1f}" r="4.5" fill="{PAL[0]}" stroke="{BG}" stroke-width="1.5"/>')
    p.append(f'<text x="{X(t)+10}" y="{Y(v)+5:.1f}" font-family="{FONT}" font-size="15" font-weight="700" fill="{CREAM}">大汉 {v}</text>')
    # legend (2 rows x 6)
    lx = L
    ly = H - 78
    for i in range(12):
        col = i % 6
        row = i // 6
        x = L + col * 182
        y = ly + row * 30
        name = MAJORS[i]["civ"]
        p.append(f'<rect x="{x}" y="{y-11}" width="22" height="4" rx="2" fill="{PAL[i]}"/>')
        p.append(f'<text x="{x+30}" y="{y-5}" font-family="{FONT}" font-size="13" fill="{"#f3e7c9" if i==0 else "#bdb6a6"}" font-weight="{700 if i==0 else 400}">{name}</text>')
    p.append("</svg>")
    open(os.path.join(OUT, "chart_score_trend.svg"), "w", encoding="utf-8").write("\n".join(p))
    print("score_trend ok")


def han_panels():
    W, H = 1180, 760
    metrics = [
        ("REPLAYDATASET_SCORE", "积分", ""),
        ("REPLAYDATASET_CITYCOUNT", "城市", "座"),
        ("REPLAYDATASET_POPULATION", "人口", ""),
        ("REPLAYDATASET_TECHSKNOWN", "已掌握科技", "项"),
        ("REPLAYDATASET_SCIENCEPERTURN", "科技产出 / 回合", ""),
        ("REPLAYDATASET_MILITARYMIGHT", "军事力量（Might）", ""),
    ]
    cols, rows = 3, 2
    gap_x, gap_y = 26, 22
    mx, my = 28, 54
    cw = (W - mx * 2 - gap_x * (cols - 1)) / cols
    ch = (H - my - 18 - gap_y * (rows - 1)) / rows
    p = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" role="img" aria-label="大汉国力六面">']
    p.append(f'<rect width="{W}" height="{H}" fill="{BG}"/>')
    p.append(f'<text x="{mx}" y="34" font-family="{FONT}" font-size="22" font-weight="700" fill="{CREAM}">大汉百年 · 六项国力</text>')
    p.append(f'<text x="{mx+198}" y="34" font-family="{FONT}" font-size="13" fill="{MUTED}">第0–109回合，每回合一个数据点</text>')
    for idx, (name, title, unit) in enumerate(metrics):
        s = series(0, name)
        c = idx % cols
        r = idx // cols
        x0 = mx + c * (cw + gap_x)
        y0 = my + r * (ch + gap_y)
        p.append(f'<rect x="{x0}" y="{y0}" width="{cw}" height="{ch}" rx="8" fill="#161a21" stroke="#242a34"/>')
        p.append(f'<text x="{x0+18}" y="{y0+30}" font-family="{FONT}" font-size="14" fill="#b8b09f">{title}</text>')
        last_t, last_v = s[-1]
        p.append(f'<text x="{x0+cw-18}" y="{y0+32}" text-anchor="end" font-family="{FONT}" font-size="24" font-weight="700" fill="#f3dfae">{last_v:,}{unit}</text>')
        px0, px1 = x0 + 18, x0 + cw - 18
        py0, py1 = y0 + 50, y0 + ch - 26
        ymin = 0
        ymax = max(v for t, v in s) * 1.1 or 1
        xmax = 109

        def X(t):
            return px0 + (px1 - px0) * t / xmax

        def Y(v):
            return py1 - (py1 - py0) * (v - ymin) / (ymax - ymin)

        # baseline
        p.append(f'<line x1="{px0}" y1="{py1}" x2="{px1}" y2="{py1}" stroke="#2a303a" stroke-width="1"/>')
        for frac in (0.25, 0.5, 0.75):
            yy = py1 - (py1 - py0) * frac
            p.append(f'<line x1="{px0}" y1="{yy:.1f}" x2="{px1}" y2="{yy:.1f}" stroke="#20252d" stroke-width="1" stroke-dasharray="2 4"/>')
        pts = [(X(t), Y(v)) for t, v in s]
        poly = " ".join(f"{x:.1f},{y:.1f}" for x, y in pts)
        area = f"{px0:.1f},{py1:.1f} " + poly + f" {px1:.1f},{py1:.1f}"
        p.append(f'<polygon points="{area}" fill="#ef5a4a" opacity="0.12"/>')
        p.append(f'<polyline points="{poly}" fill="none" stroke="#ef5a4a" stroke-width="2.2" stroke-linejoin="round" stroke-linecap="round"/>')
        p.append(f'<circle cx="{pts[-1][0]:.1f}" cy="{pts[-1][1]:.1f}" r="4" fill="#f3dfae" stroke="#11141a" stroke-width="1.5"/>')
        # start value small
        p.append(f'<text x="{px0}" y="{py1+18}" font-family="{FONT}" font-size="11" fill="#6f6a60">T0 · {s[0][1]}{unit}</text>')
        p.append(f'<text x="{px1}" y="{py1+18}" text-anchor="end" font-family="{FONT}" font-size="11" fill="#6f6a60">T{last_t}</text>')
    p.append("</svg>")
    open(os.path.join(OUT, "chart_han_panels.svg"), "w", encoding="utf-8").write("\n".join(p))
    print("han_panels ok")


def rank_bars(metric, title, subtitle, filename, fmt="{:,}"):
    W = 1180
    row_h = 40
    top = 84
    H = top + row_h * 12 + 52
    L, R = 150, 110
    pw = W - L - R
    data = []
    for m in MAJORS:
        pid = m["id"]
        s = series(pid, metric)
        val = s[-1][1] if s else 0
        data.append((m["civ"], pid, val))
    data.sort(key=lambda x: -x[2])
    vmax = max(v for _, _, v in data) * 1.05
    p = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" role="img" aria-label="{title}">']
    p.append(f'<rect width="{W}" height="{H}" fill="{BG}"/>')
    p.append(f'<text x="28" y="34" font-family="{FONT}" font-size="22" font-weight="700" fill="{CREAM}">{title}</text>')
    p.append(f'<text x="28" y="58" font-family="{FONT}" font-size="13" fill="{MUTED}">{subtitle}</text>')
    for i, (name, pid, val) in enumerate(data):
        y = top + i * row_h
        bw = pw * val / vmax if vmax else 0
        isHan = pid == 0
        bar_col = "#c84436" if isHan else "#3d4653"
        p.append(f'<text x="{L-14}" y="{y+21}" text-anchor="end" font-family="{FONT}" font-size="15" fill="{"#f3e7c9" if isHan else "#bdb6a6"}" font-weight="{700 if isHan else 400}">{name}</text>')
        p.append(f'<rect x="{L}" y="{y+6}" width="{pw}" height="20" rx="3" fill="#181c24"/>')
        if bw > 0.5:
            p.append(f'<rect x="{L}" y="{y+6}" width="{bw:.1f}" height="20" rx="3" fill="{bar_col}"/>')
        p.append(f'<text x="{L+bw+10:.1f}" y="{y+21}" font-family="{FONT}" font-size="14" font-weight="700" fill="{"#f3e7c9" if isHan else "#9a9488"}">{fmt.format(val)}</text>')
    p.append("</svg>")
    open(os.path.join(OUT, filename), "w", encoding="utf-8").write("\n".join(p))
    print(filename, "ok")


def spark_table():
    """Small HTML-free SVG: rivals comparison table with inline bars (score + might)."""
    pass


if __name__ == "__main__":
    score_trend()
    han_panels()
    rank_bars("REPLAYDATASET_SCORE", "列国积分榜 · 第109回合数据点", "存档回放数据集最新值；暹罗于第95回合后无记录，积分归零", "chart_rank_score.svg")
    rank_bars("REPLAYDATASET_MILITARYMIGHT", "列国军力榜 · 第109回合数据点", "“军事力量”为回放数据集口径，并非实际单位数量", "chart_rank_might.svg")

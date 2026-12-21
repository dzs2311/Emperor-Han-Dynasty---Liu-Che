# -*- coding: utf-8 -*-
"""Build the illustrated HTML battle report from save-derived data."""
import json, os, re, html, base64

BASE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(BASE)
OUT = ROOT
os.makedirs(OUT, exist_ok=True)

with open(os.path.join(ROOT, "data", "events_t109.json"), encoding="utf-8") as f:
    EVENTS = json.load(f)
with open(os.path.join(ROOT, "data", "report_data.json"), encoding="utf-8") as f:
    REP = json.load(f)
with open(os.path.join(ROOT, "data", "han_chronicle.json"), encoding="utf-8") as f:
    HC = json.load(f)

MAJORS = REP["majors"]
DS = REP["datasets"]
HAN = next(m for m in MAJORS if m["id"] == 0)
RANKED = sorted(MAJORS, key=lambda m: -m["score"])


def data_uri(relpath):
    """Embed an image into the HTML so the page works as a single standalone file."""
    p = os.path.join(OUT, relpath)
    mime = "image/svg+xml" if p.lower().endswith(".svg") else "image/png"
    with open(p, "rb") as fh:
        b = base64.b64encode(fh.read()).decode("ascii")
    return f"data:{mime};base64,{b}"


def clean(s):
    return re.sub(r"[\x00-\x1f\x7f]", "", s)


def esc(s):
    return html.escape(str(s), quote=True)


def yr(turn):
    if turn <= 50:
        return f"前{4000 - 70 * turn}年"
    y = (turn - 50) * 25 - 500
    if y < 0:
        return f"前{-y}年"
    if y == 0:
        return "公元1年"
    return f"公元{y}年"


def fmt(n):
    return f"{int(n):,}"


def tlabel(turn):
    return f"第{turn}回合 · {yr(turn)}"


# ---------- data extracts ----------
foundings = []
for e in EVENTS:
    if e["type"] == 1 and e["civ"] == 0:
        foundings.append((e["turn"], e["text"].replace("建立。", "").strip()))

captures = []
for e in EVENTS:
    txt = clean(e["text"])
    if e["type"] == 0 and e["civ"] == 0 and "被大汉占领" in txt:
        m = re.match(r"(.+?)\s*\((.+?)\)\s*被大汉占领", txt)
        if m:
            captures.append((e["turn"], m.group(1).strip(), m.group(2).strip()))

completions = []
for e in EVENTS:
    txt = clean(e["text"])
    if e["type"] == 0 and e["civ"] == 0 and txt.startswith("刘彻完成了"):
        name = txt.replace("刘彻完成了", "").rstrip("！!").strip()
        name = name.strip("*")
        completions.append((e["turn"], name))

golden = [e["turn"] for e in EVENTS if e["type"] == 0 and "大汉帝国文明开启了一次黄金时代" in clean(e["text"])]

capital_msgs = []
for e in EVENTS:
    txt = clean(e["text"])
    if "刘彻现在拥有最多的初始" in txt or ("失去了初始" in txt and "刘彻" in txt):
        capital_msgs.append((e["turn"], txt))

wars_by_han = []
wars_on_han = []
peaces_han = []
pacts_han = []
for e in EVENTS:
    txt = clean(e["text"])
    if e["type"] != 0:
        continue
    if txt.startswith("刘彻向") and "宣战" in txt:
        wars_by_han.append((e["turn"], txt))
    elif "向刘彻宣战" in txt:
        wars_on_han.append((e["turn"], txt))
    elif "刘彻" in txt and "和谈" in txt:
        peaces_han.append((e["turn"], txt))
    elif ("刘彻" in txt or "大汉" in txt) and ("贸易协定" in txt or "合作研究协议" in txt):
        pacts_han.append((e["turn"], txt))

# unique peace/war strings for the messy city-state war list
wars_on_han = sorted(set(wars_on_han), key=lambda x: (x[0], x[1]))

# ---------- section builders ----------
def stat_card(value, label, rank="", note=""):
    r = f'<span class="rank">{rank}</span>' if rank else ""
    n = f'<span class="note">{note}</span>' if note else ""
    return f'''<div class="stat"><div class="stat-top"><span class="stat-label">{label}</span>{r}</div><div class="stat-value">{value}</div>{n}</div>'''


def stat_strip():
    cards = [
        stat_card(fmt(HAN["score"]), "积分", "列国第 1", f"领先第二名摩洛哥 {HAN['score'] - 1568} 分"),
        stat_card(fmt(HAN["cities"]), "城市", "列国第 1", "存档第109回合数据点；计入该回合末攻取海牙的推演为 28 城"),
        stat_card(fmt(HAN["pop"]), "人口", "列国第 1", "第二名的蒙古为 233"),
        stat_card(fmt(HAN["techs"]), "已掌握科技", "列国第 1", "荷兰、阿拉伯各以 46 项紧随"),
        stat_card(fmt(HAN["policies"]), "已采用政策", "列国第 3", "摩洛哥 53、阿拉伯 50"),
        stat_card(fmt(HAN["might"]), "军事力量（Might）", "列国第 4", "前三：摩洛哥、蒙古、匈人"),
        stat_card(fmt(HAN["science"]), "科技产出 / 回合", "列国第 1", "第二名的蒙古为 1,127"),
        stat_card(fmt(HAN["culture"]), "文化产出 / 回合", "列国第 1", "第二名的摩洛哥为 2,100"),
    ]
    return '<div class="stat-grid">' + "".join(cards) + "</div>"


def timeline_items(items, cls=""):
    out = []
    for turn, name in items:
        out.append(f'<li class="{cls}"><span class="tl-t">第{turn}回合<em>{yr(turn)}</em></span><span class="tl-e">{esc(name)}</span></li>')
    return "".join(out)


def capture_items(items):
    out = []
    for turn, name, victim in items:
        out.append(f'<li class="cap"><span class="tl-t">第{turn}回合<em>{yr(turn)}</em></span><span class="tl-e"><b>{esc(name)}</b><small>原属 {esc(victim)}</small></span></li>')
    return "".join(out)


def map_figure(src, caption, cls=""):
    return f'''<figure class="map {cls}"><img src="{data_uri('images/' + src)}" alt="{esc(caption)}"><figcaption>{caption}</figcaption></figure>'''


def chart(src, caption, cls=""):
    return f'''<figure class="chart {cls}"><img src="{data_uri('images/' + src)}" alt="{esc(caption)}"><figcaption>{caption}</figcaption></figure>'''


def illustration(key, caption):
    src = data_uri('images/illus_' + key + '.jpg')
    return (f'<figure class="illus"><img src="{src}" alt="{esc(caption)}" loading="lazy">'
            f'<figcaption><span class="ai-tag">AI 插画 · Qwen-Image 2.1</span>{caption}</figcaption></figure>')


def major_table():
    cols = [("积分", "score"), ("城市", "cities"), ("人口", "pop"), ("科技", "techs"), ("政策", "policies"),
            ("军力", "might"), ("科技/回合", "science"), ("文化/回合", "culture"), ("黄金时代余回合", "golden")]
    head = "".join(f"<th>{c}</th>" for c, _ in cols)
    rows = []
    for i, m in enumerate(RANKED):
        han = m["id"] == 0
        tds = "".join(f'<td data-label="{c}">{fmt(m[k]) if k != "golden" else m[k]}</td>' for c, k in cols)
        rows.append(f'<tr class="{"han" if han else ""}"><td class="name"><span class="rk">{i+1}</span><b>{m["civ"]}</b><small>{m["leader"]}</small></td>{tds}</tr>')
    return f'''<div class="table-wrap"><table class="stats"><thead><tr><th>文明 / 领袖</th>{head}</tr></thead><tbody>{"".join(rows)}</tbody></table></div>'''


RIVAL_NOTES = {
    "摩洛哥": "积分第二，军力却居列国之首。与新迦太基、巴勒莫、哈德鲁梅三城入手，又采用 53 项政策——列国最多。",
    "阿拉伯": "积分第三，科技 46 项与荷兰并列第二。第105回合向大汉宣战，第108回合福斯塔特即告失守；战前曾与大汉签有贸易与科研协定。",
    "蒙古": "积分第四，十六城，人口 233 居第二，科技产出 1,127 亦居第二。第95回合取布拉迪斯拉发，并在草原上与祖鲁、匈人连番角力。",
    "匈人": "积分第五，军力第三。第93回合攻陷祖鲁首都乌伦迪，第76回合夺马六甲；草原铁骑是东方最锋利的刀。",
    "荷兰": "积分第六，科技 46 项。第100回合向大汉宣战，此后连失奈梅亨（T108）、海牙（T109）与开普敦（T108）；但与罗马在哈勒姆、安提乌姆、梅迪奥兰一线互有攻防。",
    "迦太基": "积分第七，军力第五。与摩洛哥交战，新迦太基、巴勒莫、哈德鲁梅相继易手，仍是海上不可轻视的力量。",
    "罗马": "积分第八，十城。与荷兰围绕哈勒姆、安提乌姆、梅迪奥兰反复拉锯，第79至95回合间数度易手。",
    "奥地利": "积分第九。第101回合向大汉宣战；此后七城尽失，维也纳于第108回合陷落，至第109回合仅余一城二口。",
    "祖鲁": "积分第十。首都乌伦迪于第93回合被匈人攻取，仅余一城；八方受敌的祖鲁已不复当年。",
    "英格兰": "积分第十一。第68至70回合，诺丁汉、伦敦、约克三城归汉，伦敦陷落时伊丽莎白失去了初始首都。仅余一城。",
    "暹罗": "回放数据在第95回合后归零。南邦、西沙差那来、素可泰、孟沙朗四城尽入大汉，素可泰陷落时兰甘亨失去了初始首都。",
}


def rival_cards():
    cards = []
    for m in RANKED:
        if m["id"] == 0:
            continue
        note = RIVAL_NOTES.get(m["civ"], "")
        cards.append(f'''<div class="rival"><div class="rival-head"><span class="rival-name">{m["civ"]}</span><span class="rival-score">{fmt(m["score"])} 分</span></div>
<div class="rival-leader">{m["leader"]}</div>
<div class="rival-stats"><span>城 <b>{m["cities"]}</b></span><span>人口 <b>{m["pop"]}</b></span><span>科技 <b>{m["techs"]}</b></span><span>军力 <b>{fmt(m["might"])}</b></span></div>
<p>{note}</p></div>''')
    return '<div class="rival-grid">' + "".join(cards) + "</div>"


def comp_table():
    rows = "".join(f'<tr><td class="t">{t}</td><td class="y">{yr(t)}</td><td>{esc(n)}</td></tr>' for t, n in completions)
    return f'''<table class="tl-table"><thead><tr><th>回合</th><th>纪年</th><th>刘彻完成</th></tr></thead><tbody>{rows}</tbody></table>'''


def found_table():
    rows = "".join(f'<tr><td class="t">{t}</td><td class="y">{yr(t)}</td><td>{esc(n)}</td></tr>' for t, n in foundings)
    return f'''<table class="tl-table"><thead><tr><th>回合</th><th>纪年</th><th>建城</th></tr></thead><tbody>{rows}</tbody></table>'''


def cap_table():
    rows = "".join(f'<tr><td class="t">{t}</td><td class="y">{yr(t)}</td><td><b>{esc(n)}</b></td><td>{esc(v)}</td></tr>' for t, n, v in captures)
    return f'''<table class="tl-table"><thead><tr><th>回合</th><th>纪年</th><th>城</th><th>原属</th></tr></thead><tbody>{rows}</tbody></table>'''


def diplo_table():
    rows = []
    for t, s in wars_by_han:
        rows.append((t, "汉宣战", s))
    for t, s in wars_on_han:
        rows.append((t, "对汉宣战", s))
    for t, s in peaces_han:
        rows.append((t, "和谈", s))
    for t, s in pacts_han:
        rows.append((t, "条约", s))
    for t, s in capital_msgs:
        rows.append((t, "都城纪事", s))
    rows.sort(key=lambda x: (x[0], x[1]))
    body = "".join(f'<tr><td class="t">{t}</td><td class="y">{yr(t)}</td><td><span class="tag">{esc(k)}</span>{esc(s)}</td></tr>' for t, k, s in rows)
    return f'''<table class="tl-table"><thead><tr><th>回合</th><th>纪年</th><th>纪事</th></tr></thead><tbody>{body}</tbody></table>'''


# ---------- CSS ----------
CSS = r"""
:root{--bg:#0b0d11;--bg2:#12151b;--panel:#161a21;--panel2:#1b2029;--line:#272c36;--gold:#d4af5c;--gold2:#f0d28c;--cream:#ece3cf;--muted:#968f81;--red:#b3392d;--red2:#ef5a4a;--ok:#4cba7e}
*{box-sizing:border-box}
html{scroll-behavior:smooth}
body{margin:0;background:var(--bg);color:var(--cream);font-family:"Microsoft YaHei","PingFang SC","Noto Sans SC","Hiragino Sans GB",system-ui,sans-serif;font-size:16px;line-height:1.9;-webkit-font-smoothing:antialiased}
img{max-width:100%}
a{color:var(--gold2);text-decoration:none}
h1,h2,h3,h4,.kai,.num{font-family:"STKaiti","KaiTi","Songti SC","SimSun",serif;font-weight:400}
.wrap{max-width:1180px;margin:0 auto;padding:0 28px}
.progress{position:fixed;top:0;left:0;height:3px;width:0;background:linear-gradient(90deg,#b3392d,var(--gold));z-index:99}
/* cover */
.cover{position:relative;background:#07080b}
.cover img{display:block;width:100%;height:auto}
.dateline{background:#0f1217;border-top:1px solid var(--line);border-bottom:1px solid var(--line)}
.dateline .wrap{display:flex;flex-wrap:wrap;gap:0;justify-content:space-between;padding-top:16px;padding-bottom:16px}
.dateline div{flex:1 1 200px;padding:4px 18px;border-left:1px solid var(--line);font-size:13px;color:var(--muted)}
.dateline div:first-child{border-left:0;padding-left:0}
.dateline b{display:block;color:var(--cream);font-size:14px;letter-spacing:.08em;margin-bottom:2px;font-weight:400}
/* nav */
.toc{position:sticky;top:0;z-index:50;background:rgba(11,13,17,.92);backdrop-filter:blur(8px);border-bottom:1px solid var(--line)}
.toc .wrap{display:flex;align-items:center;gap:6px;overflow-x:auto;height:54px;white-space:nowrap}
.toc .brand{font-family:"STKaiti","KaiTi",serif;font-size:22px;color:var(--gold2);margin-right:16px;letter-spacing:.06em}
.toc a.item{color:#c9c1ae;font-size:14px;padding:6px 12px;border-radius:4px}
.toc a.item:hover{color:var(--gold2);background:#1a1e26}
.toc a.item.active{color:#0e1014;background:var(--gold)}
/* sections */
section{padding:74px 0 10px}
.sec-head{margin-bottom:30px}
.kicker{font-size:12px;letter-spacing:.3em;color:var(--gold);text-transform:uppercase;margin-bottom:8px}
h2.title{font-size:44px;line-height:1.25;margin:0;color:var(--cream)}
h2.title span{color:var(--gold);}
.sec-sub{color:var(--muted);font-size:15px;margin-top:8px}
.lead{font-size:19px;line-height:2.05;color:#f0e8d8}
.prose{max-width:880px}
.prose p{margin:0 0 18px}
.chapter .prose > p.lead::first-letter{font-family:"STKaiti","KaiTi",serif;font-size:2.2em;float:left;line-height:1;padding:6px 10px 0 0;color:var(--gold2)}
.pull{margin:26px 0;padding:20px 26px;border-left:3px solid var(--red2);background:linear-gradient(90deg,rgba(179,57,45,.14),rgba(179,57,45,0));font-family:"STKaiti","KaiTi",serif;font-size:23px;line-height:1.7;color:#f4e8cd}
.note{font-size:13px;color:var(--muted)}
hr.sep{border:0;border-top:1px solid var(--line);margin:34px 0}
/* chapter */
.chapter{position:relative}
.chapter .wrap{position:relative}
.ch-num{font-family:"STKaiti","KaiTi",serif;font-size:120px;line-height:1;color:rgba(212,175,92,.16);position:absolute;right:0;top:-22px;pointer-events:none;user-select:none}
.ch-meta{display:flex;flex-wrap:wrap;gap:10px 22px;color:var(--muted);font-size:14px;margin:14px 0 26px;padding-bottom:14px;border-bottom:1px solid var(--line)}
.ch-meta b{color:var(--gold2);font-weight:400}
.two-col{display:grid;grid-template-columns:1.1fr .9fr;gap:34px;align-items:start}
@media(max-width:900px){.two-col{grid-template-columns:1fr}}
/* stats */
.stat-grid{display:grid;grid-template-columns:repeat(4,1fr);gap:14px;margin:26px 0 10px}
@media(max-width:980px){.stat-grid{grid-template-columns:repeat(2,1fr)}}
@media(max-width:520px){.stat-grid{grid-template-columns:1fr}}
.stat{background:linear-gradient(160deg,#181c24,#12151b);border:1px solid var(--line);border-radius:6px;padding:16px 18px 14px;position:relative;overflow:hidden}
.stat:before{content:"";position:absolute;left:0;top:0;width:100%;height:2px;background:linear-gradient(90deg,var(--red),var(--gold));opacity:.75}
.stat-top{display:flex;justify-content:space-between;align-items:center;margin-bottom:6px}
.stat-label{font-size:13px;color:var(--muted);letter-spacing:.05em}
.rank{font-size:11px;color:var(--gold);border:1px solid rgba(212,175,92,.4);border-radius:20px;padding:1px 8px}
.stat-value{font-family:"STKaiti","KaiTi",Georgia,serif;font-size:40px;line-height:1.15;color:#f6e7c4;letter-spacing:.02em}
.stat .note{display:block;margin-top:6px;line-height:1.55;font-size:12px;color:#8b8578}
/* events */
.event-box{margin:26px 0 8px}
.event-box h4{font-size:22px;margin:0 0 12px;color:var(--gold2);letter-spacing:.05em}
ul.events{list-style:none;margin:0;padding:0;display:grid;grid-template-columns:1fr 1fr;gap:8px 22px}
@media(max-width:760px){ul.events{grid-template-columns:1fr}}
ul.events li{display:flex;gap:14px;align-items:baseline;padding:7px 0;border-bottom:1px dashed #262b34;font-size:14px}
.tl-t{flex:0 0 138px;color:var(--gold2);font-size:13px;white-space:nowrap}
.tl-t em{display:inline-block;color:var(--muted);font-style:normal;margin-left:8px}
.tl-e{color:#d6cebd}
.tl-e b{color:#f3e7c9;font-weight:500}
.tl-e small{display:block;color:var(--muted);font-size:12px;line-height:1.5}
/* figures */
figure{margin:30px 0 10px}
figure img{display:block;width:100%;height:auto;border:1px solid #2a2f39;border-radius:4px;background:#11141a;cursor:zoom-in}
figcaption{color:var(--muted);font-size:13px;padding:10px 4px 0;line-height:1.7}
figcaption b{color:var(--gold2);font-weight:400}
.chart{margin:22px 0 6px}
.chart img{cursor:default}
figure.illus{margin:26px 0 8px}
figure.illus img{border:1px solid #3a3125;box-shadow:0 14px 44px rgba(0,0,0,.45)}
.ai-tag{display:inline-block;font-size:11px;letter-spacing:.06em;color:#0e1014;background:var(--gold);border-radius:3px;padding:1px 7px;margin-right:8px;vertical-align:1px}
/* rivals */
.rival-grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(255px,1fr));gap:14px;margin:22px 0 10px}
.rival{background:#141820;border:1px solid var(--line);border-radius:6px;padding:16px 18px}
.rival-head{display:flex;justify-content:space-between;align-items:baseline}
.rival-name{font-family:"STKaiti","KaiTi",serif;font-size:26px;color:#f2e5c6}
.rival-score{color:var(--gold2);font-size:14px}
.rival-leader{font-size:12px;color:var(--muted);margin-bottom:10px}
.rival-stats{display:flex;flex-wrap:wrap;gap:6px 14px;font-size:12px;color:var(--muted);border-top:1px solid #232831;border-bottom:1px solid #232831;padding:7px 0;margin-bottom:8px}
.rival-stats b{color:#e8dcc2;font-weight:500}
.rival p{margin:0;font-size:13px;line-height:1.75;color:#bdb5a4}
/* table */
.table-wrap{overflow-x:auto;margin:22px 0 8px;border:1px solid var(--line);border-radius:6px;background:#12161c}
table{border-collapse:collapse;width:100%;font-size:13px}
th,td{padding:9px 12px;text-align:right;border-bottom:1px solid #222730;white-space:nowrap}
th{background:#171c24;color:var(--gold2);font-weight:500;font-size:12px;letter-spacing:.05em}
td.name{text-align:left;min-width:170px;white-space:nowrap}
td.name b{color:#efe3c8;font-weight:500;margin-left:6px}
td.name small{display:block;color:var(--muted);font-size:11px;margin-left:24px}
td .rk{display:inline-block;width:18px;height:18px;line-height:18px;text-align:center;border-radius:50%;background:#232934;color:#c9c1ae;font-size:11px}
tr.han td{background:rgba(179,57,45,.18);color:#f7ead0}
tr.han td.name b{color:#ffe9b7}
tbody tr:last-child td{border-bottom:0}
/* timeline table */
table.tl-table td,table.tl-table th{text-align:left;white-space:normal}
table.tl-table td.t{color:var(--gold2);width:64px;white-space:nowrap}
table.tl-table td.y{color:var(--muted);width:110px;white-space:nowrap}
table.tl-table b{color:#f3e7c9;font-weight:500}
.tag{display:inline-block;font-size:11px;padding:1px 7px;border-radius:3px;background:#242a34;color:var(--gold2);margin-right:8px}
/* details */
details{margin:14px 0;border:1px solid var(--line);border-radius:6px;background:#12161c;overflow:hidden}
details>summary{cursor:pointer;padding:14px 18px;color:var(--gold2);font-size:16px;font-family:"STKaiti","KaiTi",serif;letter-spacing:.04em;list-style:none}
details>summary::-webkit-details-marker{display:none}
details>summary:before{content:"＋";margin-right:10px;color:var(--red2)}
details[open]>summary:before{content:"－"}
details .details-body{padding:0 18px 14px}
/* epilogue */
.epilogue{background:#101319;border:1px solid var(--line);border-radius:8px;padding:34px 38px;margin:26px 0 10px;position:relative}
.epilogue:before{content:"史官曰";position:absolute;right:26px;top:18px;font-family:"STKaiti","KaiTi",serif;color:rgba(212,175,92,.28);font-size:54px;writing-mode:vertical-rl;letter-spacing:.2em}
.epilogue p{font-family:"STKaiti","KaiTi",serif;font-size:21px;line-height:1.95;color:#f0e6cf;margin:0 0 14px;max-width:820px}
.epilogue p:last-child{margin-bottom:0}
/* appendix */
.method{background:#12161c;border:1px solid var(--line);border-radius:6px;padding:20px 24px;font-size:14px;color:#c4bcab;line-height:1.95}
.method li{margin-bottom:8px}
.method code{background:#1d222b;border:1px solid #2a303b;border-radius:3px;padding:1px 6px;font-size:12px;color:var(--gold2);word-break:break-all}
/* footer */
footer{border-top:1px solid var(--line);margin-top:60px;padding:30px 0 46px;color:var(--muted);font-size:13px}
footer .wrap{display:flex;flex-wrap:wrap;justify-content:space-between;gap:14px}
/* lightbox */
.lightbox{position:fixed;inset:0;background:rgba(5,6,8,.94);z-index:200;display:none;align-items:center;justify-content:center;padding:24px;cursor:zoom-out}
.lightbox.open{display:flex}
.lightbox img{max-width:96vw;max-height:94vh;border:1px solid #3a3224;box-shadow:0 20px 80px rgba(0,0,0,.7)}
.to-top{position:fixed;right:22px;bottom:22px;width:42px;height:42px;border-radius:50%;border:1px solid rgba(212,175,92,.45);background:rgba(15,18,23,.9);color:var(--gold2);font-size:18px;cursor:pointer;display:none;z-index:90;line-height:40px;text-align:center}
.to-top.show{display:block}
@media(max-width:760px){
  h2.title{font-size:32px}.ch-num{font-size:80px;top:-12px}
  section{padding:52px 0 8px}.wrap{padding:0 18px}
  .lead{font-size:17px}.prose p{font-size:15px}
  .epilogue{padding:24px 20px}.epilogue p{font-size:18px}
  .cover img{min-height:320px;object-fit:cover}
}
/* Han mod chronicle */
.era-track{display:flex;flex-wrap:wrap;gap:6px;margin:20px 0 6px}
.era-node{flex:1 1 78px;min-width:72px;border:1px solid var(--line);border-radius:5px;padding:8px 6px 7px;background:#12161d;text-align:center}
.era-node .en{font-family:"STKaiti","KaiTi",serif;font-size:20px;color:#8a8375;line-height:1.3}
.era-node .et{font-size:11px;color:#6f6a60}
.era-node .eh{font-size:10px;color:#6f6a60;margin-top:3px;line-height:1.4}
.era-node.done .en{color:var(--gold2)}
.era-node.cur{border-color:var(--red2);background:linear-gradient(160deg,rgba(179,57,45,.32),#151920)}
.era-node.cur .en{color:#ffeab8}
.era-node.cur .eh{color:#c9b58f}
.three-col{display:grid;grid-template-columns:repeat(3,1fr);gap:14px;margin:18px 0 8px}
@media(max-width:900px){.three-col{grid-template-columns:1fr}}
.ch-card{background:#141820;border:1px solid var(--line);border-radius:6px;padding:16px 18px}
.ch-card h4{margin:0 0 8px;font-family:"STKaiti","KaiTi",serif;font-weight:400;font-size:22px;color:var(--gold2)}
.ch-card p{margin:0 0 6px;font-size:13.5px;line-height:1.8;color:#c9c1b0}
.ch-card small{color:var(--muted)}
table.cl th,table.cl td{text-align:left;vertical-align:top;white-space:normal}
table.cl td.t{white-space:nowrap;color:var(--gold2);width:96px}
table.cl td.t small{display:block;color:var(--muted);font-size:11px}
table.cl td.ev b{display:block;color:#f3e7c9;font-weight:500;font-size:14px}
table.cl td.ev small{display:block;color:var(--muted);font-size:12px;line-height:1.65}
table.cl td.ev small .src{color:#7f796d}
table.cl td.ch{white-space:nowrap;color:#f0d28c}
table.cl td.trg{color:#b7af9e;font-size:12px;line-height:1.6}
.opt{display:inline-block;width:20px;height:20px;line-height:20px;text-align:center;border-radius:50%;background:var(--red);color:#fff;font-size:11px;margin-right:6px}
table.pts td,table.pts th{text-align:right}
table.pts td:first-child,table.pts td:nth-child(2),table.pts th:first-child,table.pts th:nth-child(2){text-align:left}
td.grpcell{font-family:"STKaiti","KaiTi",serif;font-size:20px;color:var(--gold2);vertical-align:middle;text-align:center!important;width:70px}
td.grpcell small{display:block;font-family:"Microsoft YaHei",sans-serif;font-size:11px;color:var(--muted)}
.chip-row{display:flex;flex-wrap:wrap;gap:8px;margin:10px 0 0}
.chip{font-size:12px;border:1px solid #2c323d;border-radius:20px;padding:2px 10px;color:#c6beac;background:#141820}
@media print{
  .toc,.progress,.to-top{display:none}
  section{padding:24px 0 0;page-break-inside:avoid}
  body{background:#fff;color:#222}
}
"""

JS = r"""
(function(){
  const bar=document.querySelector('.progress');
  const links=[...document.querySelectorAll('.toc a.item')];
  const secs=links.map(a=>document.querySelector(a.getAttribute('href'))).filter(Boolean);
  function onScroll(){
    const h=document.documentElement;
    const y=h.scrollTop||document.body.scrollTop;
    const max=h.scrollHeight-h.clientHeight;
    if(bar) bar.style.width=(max>0? y/max*100:0)+'%';
    let cur=null;
    secs.forEach(s=>{ if(s.getBoundingClientRect().top<=130) cur=s; });
    links.forEach(a=>a.classList.toggle('active', cur && a.getAttribute('href')==='#'+cur.id));
    const top=document.querySelector('.to-top');
    if(top) top.classList.toggle('show', y>900);
  }
  window.addEventListener('scroll',onScroll,{passive:true});
  window.addEventListener('load',onScroll);
  const lb=document.querySelector('.lightbox');
  document.querySelectorAll('figure.map img, figure.chart img').forEach(img=>{
    // charts are not zoomable in lightbox
  });
  document.querySelectorAll('figure.map img').forEach(img=>{
    img.addEventListener('click',()=>{ if(lb){ lb.querySelector('img').src=img.src; lb.classList.add('open'); }});
  });
  if(lb){ lb.addEventListener('click',()=>lb.classList.remove('open')); document.addEventListener('keydown',e=>{ if(e.key==='Escape') lb.classList.remove('open'); }); }
  const top=document.querySelector('.to-top');
  if(top) top.addEventListener('click',()=>window.scrollTo({top:0,behavior:'smooth'}));
})();
"""

# ---------- assemble ----------
NAV = [
    ("prologue", "卷首"), ("overview", "大势"), ("chronicle", "编年"), ("ch1", "壹 龙兴"), ("ch2", "贰 伦敦"),
    ("ch3", "叁 素可泰"), ("ch4", "肆 维也纳"), ("finale", "终章"), ("appendix", "附录"),
]
nav_html = "".join(f'<a class="item" href="#{i}">{t}</a>' for i, t in NAV)

# ---- chapter 1 lists
f1 = [(t, n) for t, n in foundings if t <= 47]
c1 = [(t, n) for t, n in completions if t <= 47]
c1_html = "".join(f'<li><span class="tl-t">第{t}回合<em>{yr(t)}</em></span><span class="tl-e">{esc(n)}</span></li>' for t, n in c1)

f2caps = [(t, n, v) for t, n, v in captures if 68 <= t <= 74]
f3caps = [(t, n, v) for t, n, v in captures if 86 <= t <= 95]
f4caps = [(t, n, v) for t, n, v in captures if 100 <= t <= 109]


# ---- Han mod own chronicle (Player[0] ScriptData) ----
KEY_LABEL = {
    "WAR_HOU": "封侯", "WAR_CITY": "取城", "WAR_ELITE": "精锐", "WAR_LEVEL": "等级",
    "SVC_WONDER": "世界奇观", "SVC_NWONDER": "国家奇观", "SVC_ALLY": "城邦盟友",
    "SVC_GP": "伟人", "SVC_CITY": "建城", "SVC_EVENT": "编年事件",
}


def num1(x):
    x = round(float(x), 2)
    if abs(x - round(x)) < 1e-9:
        return str(int(round(x)))
    return ("%.2f" % x).rstrip("0").rstrip(".")


def opt_label(o):
    return "甲" if o == 1 else "乙" if o == 2 else str(o)


def build_chronicle():
    hc = HC
    pts = num1(hc["points_total"])
    war_pts = num1(sum(r["pts"] for r in hc["war"]))
    svc_pts = num1(sum(r["pts"] for r in hc["svc"]))
    nxt = hc.get("next_era")
    era_hist = next((e["history"] for e in hc["eras"] if e["current"]), "")
    ev_done, ev_miss = hc["events_done"], hc["events_missing"]
    v = hc["var"]
    n_total = len(ev_done) + len(ev_miss)
    cards = [
        stat_card(esc(hc["era_name"]), "当前纪年", "第 9 纪年", f"{esc(era_hist)} · 编年点数 {pts}，已过阈值 {hc['era_threshold']}"),
        stat_card(pts, "编年功勋", "", f"战功 {war_pts} + 事功 {svc_pts}"),
        stat_card(f"{len(ev_done)} / {n_total}", "已触发汉家事件", "", f"尚余 {len(ev_miss)} 条未触发"),
        stat_card(esc(nxt["name"]) if nxt else "—", "下一纪年", (f"还差 {num1(nxt['need'])} 点" if nxt else ""), (f"阈值 {nxt['threshold']}" if nxt else "")),
        stat_card(f"{v.get('c_captured', 0)} / {v.get('c_founded', 0)}", "取城 / 建城", "", "汉家事件系统 HANVAR 累计"),
        stat_card(f"{v.get('c_kills', 0)} / {v.get('c_lost', 0)}", "击杀 / 损失", "", "单位级累计，与回放事件口径不同"),
        stat_card(str(len(hc["fiefs"])), "侯国", "", " · ".join(f"{f['county']}（{f['jun']}）" for f in hc["fiefs"])),
        stat_card(f"{len(hc['owned_relics'])} / {len(hc['relics'])}", "汉家宝物", "", "缺：" + "、".join(r["name"] for r in hc["missing_relics"])),
    ]
    stats = '<div class="stat-grid">' + "".join(cards) + "</div>"

    era_track = "".join(
        f'<div class="era-node {"done" if e["reached"] else ""} {"cur" if e["current"] else ""}">'
        f'<div class="en">{esc(e["name"])}</div><div class="et">{e["threshold"]}</div>'
        f'<div class="eh">{esc(e["history"])}</div></div>'
        for e in hc["eras"]
    )

    def pts_group(label, rows):
        out = []
        for i, r in enumerate(rows):
            g = (f'<td class="grpcell" rowspan="{len(rows)}">{label}<small>'
                 f'{num1(sum(x["pts"] for x in rows))} 点</small></td>') if i == 0 else ""
            out.append(
                f'<tr>{g}<td>{esc(r["label"])}</td><td>{num1(r["count"])}</td>'
                f'<td>{num1(r["cap"])}</td><td>{num1(r["points"])}</td><td>{num1(r["pts"])}</td></tr>')
        return "".join(out)

    pts_html = (
        '<div class="table-wrap"><table class="pts"><thead><tr><th>类别</th><th>项目</th><th>原始次数</th>'
        '<th>计入上限</th><th>每项功勋</th><th>计入功勋</th></tr></thead><tbody>'
        + pts_group("战功", hc["war"]) + pts_group("事功", hc["svc"])
        + f'<tr><td colspan="5"><b>合计</b></td><td><b>{pts}</b></td></tr></tbody></table></div>')

    ev_rows = []
    for e in ev_done:
        poem = esc(e["poem"]).replace("\n", "<br>")
        src = f'<span class="src">——{esc(e["src"])}</span>' if e["src"] else ""
        ev_rows.append(
            f'<tr><td class="t">第{e["turn"]}回合<small>{yr(e["turn"])}</small></td>'
            f'<td class="ev"><b>{esc(e["poemname"])} · {esc(e["title"])}</b><small>{poem}<br>{src}</small></td>'
            f'<td class="ch">{esc(e["era"])}</td>'
            f'<td class="ch"><span class="opt">{esc(opt_label(e["opt"]))}</span>{esc(e["choice"])}</td>'
            f'<td class="trg">{esc(e["trig"])}</td></tr>')
    ev_table = (
        '<div class="table-wrap"><table class="cl"><thead><tr><th>回合 / 纪年</th><th>诗题 · 汉家事件</th>'
        '<th>编年</th><th>抉择（甲 / 乙）</th><th>触发缘由</th></tr></thead><tbody>'
        + "".join(ev_rows) + "</tbody></table></div>")

    miss_rows = "".join(
        f'<li><span class="tl-t">{esc(e["era"])}</span><span class="tl-e"><b>{esc(e["poemname"])} · {esc(e["title"])}</b>'
        f'<small>触发：{esc(e["trig"])}</small></span></li>'
        for e in ev_miss)

    def nonm_text(r):
        k, key = r["kind"], r["key"]
        if k == "E":
            ev = next((x for x in ev_done if x["id"] == key), None)
            name = f'{ev["poemname"]} · {ev["title"]}' if ev else key
            return "编年事件", name
        typ = "战功" if k == "W" else "事功"
        return typ, f'{KEY_LABEL.get(key, key)}：{r["name"] or ""}'

    log_rows = []
    for r in hc["log_non_m"]:
        typ, txt = nonm_text(r)
        log_rows.append(
            f'<tr><td class="t">第{r["turn"]}回合<small>{yr(r["turn"])}</small></td>'
            f'<td class="ch">{esc(typ)}</td><td>{esc(txt)}</td></tr>')
    log_table = (
        '<div class="table-wrap"><table class="cl"><thead><tr><th>回合</th><th>类别</th><th>记事</th></tr></thead><tbody>'
        + "".join(log_rows) + "</tbody></table></div>")

    ms = hc["log_m_summary"]
    top_txt = "、".join(f'{t["name"]}（{t["lv"]} 阶）' for t in ms["top"][:8])
    lc = hc["log_counts"]
    m_html = (
        f'<p>存档年表共 <b>{hc["log_total"]}</b> 条：爵位晋升 M {lc.get("M", 0)} 条（MIL {ms["mil"]} + WU {ms["wu"]}）、'
        f'战功 W {lc.get("W", 0)} 条、事功 S {lc.get("S", 0)} 条、编年事件 E {lc.get("E", 0)} 条。'
        f'MIL 晋升中军阶较高者：{esc(top_txt)}；WU 类为“{esc("、".join(ms["wu_names"]))}”的 1–7 阶共 7 条。</p>')

    pol_names = "、".join(p["name"] for p in hc["policies"] if p["idx"] >= 0)
    fief_txt = "、".join(f"{f['county']}（{f['jun']}）" for f in hc["fiefs"])
    owned = "、".join(r["name"] for r in hc["owned_relics"])
    missing = "、".join(r["name"] for r in hc["missing_relics"])
    three = (
        '<div class="three-col">'
        f'<div class="ch-card"><h4>纪年政策</h4><p>常驻：独尊儒术</p><p>当前生效：{esc(pol_names)}</p>'
        f'<p><small>存档 HANCHRON_POL=3,2,7,-1（第 4 槽空）。基础 2 槽；元封起再 +1；集齐 10 件宝物再加 1 槽——本档 8 件宝物，故为 3 槽。</small></p></div>'
        f'<div class="ch-card"><h4>侯国</h4><p>{esc(fief_txt)}</p>'
        f'<p><small>存档 HANHOU 两条；年表第 106 回合记“封侯：榆次”。</small></p></div>'
        f'<div class="ch-card"><h4>汉家宝物</h4><p>已得 {len(hc["owned_relics"])} / {len(hc["relics"])}：{esc(owned)}</p>'
        f'<p><small>未得：{esc(missing)}。存档 HANBOX={hc["relic_mask"]}（10 位宝物掩码）。</small></p></div>'
        '</div>')

    flag_names = [
        ("f_monument", "首座纪念碑"), ("f_mounted", "首支骑乘单位"), ("f_temple", "首座寺庙"),
        ("f_tradeRoute", "首条商路"), ("f_garden", "首座园林"), ("f_granary", "首座粮仓"),
        ("f_wonder", "首座奇观"),
    ]
    chips = "".join(f'<span class="chip">{esc(name)} · 已记</span>' for key, name in flag_names if v.get(key))

    return f'''<section id="chronicle"><div class="wrap">
<div class="sec-head"><div class="kicker">HAN CHRONICLE · 汉家编年</div><h2 class="title">存档里的另一部史书：<span>太始纪事</span></h2>
<div class="sec-sub">大汉模组自有事件系统 · 玩家 ScriptData（HANEVT / HANCHRON / HANVAR / HANHOU / HANBOX / HANCHRON_LOG）</div></div>
<div class="prose">
<p class="lead">上一版战报只翻了原版的“回放”，漏掉了大汉模组自己的那部史书。它不在回放事件里，而在玩家对象的脚本数据里：<code>HANEVT</code> 记下 45 条已触发的汉家事件以及当时的甲、乙抉择；<code>HANCHRON</code> 记下战功与事功；<code>HANCHRON_ERA</code> 记下当前年号；此外还有纪年政策槽、侯国、宝物，以及一份 200 条的年表。</p>
<p>这套事件系统叫“大汉编年”：53 条与汉武一朝诗文、典故相关的事件，按条件触发，触发后须在甲、乙两案中择一，然后把“事件:选择:回合”写进存档。到第 109 回合，53 条里已经触发了 45 条；编年功勋 {pts} 点，已经越过“太始”的门槛（160），距“征和”（180）还差 {num1(nxt['need']) if nxt else '—'} 点。</p>
</div>
{illustration("chronicle", "太史秉笔：秘府烛光下，史官编年纪事。诗与史同席，正是汉家编年的底色。")}
{stats}
<h3 class="kai" style="font-size:28px;color:var(--gold2);margin:34px 0 8px;font-weight:400">十一纪年：此刻是太始</h3>
<div class="era-track">{era_track}</div>
<p class="note">纪年只由“战功 + 事功”推动，与科技时代脱钩（模组设定）。当前“太始”对应史事“西域都护成形”；其后是“征和·巫蛊之祸”与“后元·轮台诏”。</p>
<h3 class="kai" style="font-size:28px;color:var(--gold2);margin:34px 0 8px;font-weight:400">编年功勋：{pts} 点的来历</h3>
{pts_html}
<p class="note">战功 {war_pts} 点 + 事功 {svc_pts} 点 = {pts} 点。原始计数按模组上限折算后才计入功勋（例如等级 322 只计 40，编年事件 71 只计 53）。</p>
<h3 class="kai" style="font-size:28px;color:var(--gold2);margin:34px 0 8px;font-weight:400">汉家事件四十五则（按触发回合）</h3>
{ev_table}
<p class="note">“抉择”栏的甲 / 乙对应存档 HANEVT 的 opt=1 / 2；诗题、诗句、出处、触发缘由均取自模组文本表 TXT_KEY_HAN_EVT_&lt;id&gt;_*。同一事件只记一次；触发回合来自存档记录的 Game.GetGameTurn()。</p>
<details><summary>尚未触发的 8 条汉家事件</summary><div class="details-body"><ul class="events">{miss_rows}</ul></div></details>
<h3 class="kai" style="font-size:28px;color:var(--gold2);margin:34px 0 8px;font-weight:400">纪年政策 · 侯国 · 宝物</h3>
{three}
<div class="chip-row">{chips}</div>
<h3 class="kai" style="font-size:28px;color:var(--gold2);margin:34px 0 8px;font-weight:400">汉家年表：存档里最后 200 条</h3>
{m_html}
{log_table}
<p class="note">模组把 <code>HANCHRON_LOG</code> 上限设为 200 条（LOG_MAX=200）。本档年表已满 200 条，因而只保留第 104–109 回合的晋升与功勋记录，更早的年表条目已被滚动丢弃；编年事件本身另存于 HANEVT（45 条完整保留）。上表为其中非晋升条目（W/S/E）共 {len(hc["log_non_m"])} 条。</p>
</div></section>
'''


parts = []
parts.append(f'''<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>大汉战报 · 武帝纪 · 第109回合（公元975年）</title>
<style>{CSS}</style>
</head>
<body>
<div class="progress"></div>
<header class="cover"><img src="{data_uri('assets/cover.png')}" alt="大汉战报 封面：汉武帝刘彻立于未央宫"><div class="dateline"><div class="wrap">
<div><b>存档</b>刘彻_0109 AD-0975.Civ5Save</div>
<div><b>回合 / 纪年</b>第 109 回合 · 公元 975 年</div>
<div><b>局设</b>皇帝难度 · 史诗速度 · 巨大地图 · 大陆</div>
<div><b>解析记录</b>1813 条回放事件 · 36 名有数据玩家</div>
</div></div></header>
<nav class="toc"><div class="wrap"><a class="brand" href="#top">大汉战报</a>{nav_html}</div></nav>
<main id="top">
''')

# prologue
parts.append(f'''<section id="prologue"><div class="wrap">
<div class="sec-head"><div class="kicker">PROLOGUE · 卷首</div><h2 class="title">十二面旗帜，<span>与一百零九个回合</span></h2></div>
<div class="prose">
<p class="lead">公元前四千年，黄河之南，关中平原上立起一座新城——长安。那是第0回合。同一年，世界的另外十一个角落也竖起了旗帜：维也纳、乌伦迪、阿姆斯特丹、阿提拉王庭、马拉喀什、麦加、素可泰、哈拉和林、伦敦、迦太基、罗马。二十四座城邦散落其间，像是谁在棋盘上随手撒下的一把星子。</p>
<p>一百零九个回合之后，公元975年，大汉的旗帜已插在伦敦与素可泰的城头；维也纳的城门在汉军面前洞开；奥地利的七座城池，在第103至108回合间次第易帜。史官翻开存档，回放记录一共1813条：从第一座城奠基，到最后一座城易主，每一句话、每一个回合、每一格土地的归属，都留在里面。</p>
<p>这不是一篇凭想象写成的战报。下面的每一个数字，都来自存档本身；每一张地图，都由回放中的拓地与易主事件重新绘成；每一段对话般的“实录”，都是游戏当日写下的原句。只有篇末的“史官曰”，才是一个读者的感慨。</p>
</div>
<blockquote class="pull">“存档里的战报，比任何写作都更诚实：它记得你第30回合的黄金时代，也记得你第101回合被三个邻居同时宣战。”</blockquote>
</div></section>
''')

# overview
parts.append(f'''<section id="overview"><div class="wrap">
<div class="sec-head"><div class="kicker">OVERVIEW · 大势</div><h2 class="title">公元975年：<span>一超，十一强</span></h2>
<div class="sec-sub">第109回合数据点 · 12个主要文明 · 24个城邦</div></div>
<p class="lead">先看终点。大汉积分2577，领先第二名摩洛哥1009分；城市27座、人口419口、已掌握科技49项、政策49项；每回合产出科技1753、文化6118；实际控制土地679格。这是一份在“量”上全面领先的成绩单。</p>
{stat_strip()}
<div class="prose">
<p>但数字里也藏着更耐人寻味的地方：大汉的<strong>国库只有3160金币，在列国中仅列第六</strong>；军事力量146,377，排在摩洛哥、蒙古、匈人之后，仅列第四。它并不是靠囤积财富或穷兵黩武取胜的。</p>
<p>它赢在别处——赢在每回合1753的科技产出、6118的文化产出，赢在49项科技与49项政策带来的复利，也赢在最后十回合那场令人措手不及的三线反击。数据集的曲线告诉我：从第11回合起，积分榜头名就再也没有换过主人（只有第5、第10回合短暂旁落）。</p>
</div>
{chart("chart_rank_score.svg", "列国积分榜（第109回合数据点）。大汉2577分，摩洛哥1568分，阿拉伯1475分——三国构成本局的第一梯队。")}
{chart("chart_score_trend.svg", "列国积分走势（第0–109回合）。红线为大汉：第5、第10回合曾短暂旁落，第10回合之后完成反超并再未让出榜首；第100回合之后曲线陡然抬升，正是最后十回合的战争红利。")}
</div></section>
''')

# Han mod's own chronicle (ScriptData)
parts.append(build_chronicle())

# chapter 1
parts.append(f'''<section id="ch1" class="chapter"><div class="wrap"><div class="ch-num">壹</div>
<div class="sec-head"><div class="kicker">CHAPTER I · 草创</div><h2 class="title">龙兴关中：<span>把奇观当城墙来修</span></h2></div>
<div class="ch-meta"><span><b>前4000年 — 前710年</b></span><span>第 0 — 47 回合</span><span>长安 · 洛阳 · 邯郸 · 临淄 · 宛县 · 成都</span></div>
<div class="prose">
<p class="lead">大汉的开局并不喧哗。第0回合，长安建立；第13回合，洛阳；第22回合，邯郸；第30回合，临淄；第37回合，宛县；第47回合，成都。前47回合，一座又一座城沿着关中与中原铺开，节奏稳健得像在田垄间插秧。</p>
<p>真正让近邻坐不住的，是刘彻把奇观修成了流水线。第6回合，一份回合记录里同时出现了“洛阳武库”“麒麟阁”“尚方”三条完成记录。第20回合，阿尔忒弥斯神庙落成；第23回合，“斯巴达军国制”；第30回合，大汉第一次开启黄金时代；第35、37、38回合，神谕所、帕特农神庙、摩索拉斯基陵墓接连竣工；第43回合，未央宫落成——那是大汉的宫廷，也是后来一切“工程”的原点。</p>
<p>同一时期的列国也没有闲着：第24回合，奥地利抢下兵马俑；第26回合，祖鲁建成大图书馆；第28回合，迦太基完成太阳神巨像；第29回合，摩洛哥竖起巨石阵。第39回合，伊丽莎白向玛丽亚·特蕾西亚宣战；第40回合，威廉·奥兰治修完长城。世界在争吵中迈向古典时代，而大汉在争吵中修完了自己的宫室。</p>
<p>到第47回合，成都落成，大汉六城并立；数据集第48回合点显示积分656，居列国第一。此刻它已完成11项奇观、制度与工程，而帝国真正的底牌，是那些看似不直接产生刀剑的东西：学宫、律令、粮仓与驿道。</p>
</div>
<blockquote class="pull">“前47回合，大汉的工地没有停过：11条‘刘彻完成了……’记录，比任何一场战役都更能解释后来的胜势。”</blockquote>
{illustration("ch1", "营建长安：夯土、汉阙与未央宫在晨光中次第成形，民夫与工匠如潮。")}
<div class="event-box"><h4>第47回合前 · 汉家事略</h4><ul class="events">{c1_html}</ul></div>
{map_figure("map_t040.png", "<b>第40回合 · 公元前1200年</b>　汉有五城，积分535，人口38。红色为汉方疆域：尚在关中一隅，四周是奥地利、英格兰、暹罗、阿拉伯与荷兰的格子。")}
</div></section>
''')

# chapter 2
parts.append(f'''<section id="ch2" class="chapter"><div class="wrap"><div class="ch-num">贰</div>
<div class="sec-head"><div class="kicker">CHAPTER II · 伦敦</div><h2 class="title">三回合，下三城：<span>伦敦的钟声</span></h2></div>
<div class="ch-meta"><span><b>前50年 — 公元100年</b></span><span>第 68 — 74 回合</span><span>诺丁汉 · 伦敦 · 约克</span></div>
<div class="prose">
<p class="lead">第68回合，刘彻的战争宣言第一次出现在回放里：大汉向伊丽莎白宣战。同一天，安特卫普、科伦坡、布拉格、迪拜、墨尔本五座城邦也向英格兰宣战——英格兰一夜之间四面楚歌。</p>
<p>汉军的战果来得比外交辞令更快。第68回合，诺丁汉陷落；第70回合，伦敦、约克同日易帜。回放记录里，伊丽莎白在这一回合失去了初始首都，而“刘彻现在拥有最多的初始首都(2)”——长安之外，伦敦成了第一座。</p>
<p>这不是一场漫长的战争。第74回合，伊丽莎白与刘彻和谈，战事结束。三回合，三城。英格兰从四城之主沦为只剩一城的边陲：到第109回合，她的科技仍停留在24项，人口7口，军事力量1,801，积分266。而那座岛上的钟声，从此为长安而鸣。</p>
<p>也是在这次战事前后，刘彻完成了“新航路开辟”（第70回合）与“汉萨同盟”（第74回合）。战船与商路，一武一文，几乎同时向海洋伸展。</p>
</div>
{illustration("ch2", "兵临城下：汉军铁骑与攻城器械围住不列颠的石城，晨雾里矛林如海。")}
<div class="event-box"><h4>第68–74回合 · 受降录</h4><ul class="events">{capture_items(f2caps)}</ul></div>
{map_figure("map_t070.png", "<b>第70回合 · 公元1年</b>　汉有十四城，积分1152，人口135。红色自关中向西连成一片：原英格兰诸城（伦敦、约克、诺丁汉）已与汉土相接。")}
</div></section>
''')

# chapter 3
parts.append(f'''<section id="ch3" class="chapter"><div class="wrap"><div class="ch-num">叁</div>
<div class="sec-head"><div class="kicker">CHAPTER III · 素可泰</div><h2 class="title">素可泰陷落：<span>十年取暹罗</span></h2></div>
<div class="ch-meta"><span><b>公元400年 — 公元675年</b></span><span>第 86 — 95 回合</span><span>南邦 · 西沙差那来 · 素可泰 · 孟沙朗</span></div>
<div class="prose">
<p class="lead">第86回合，刘彻向兰甘亨宣战。同一天，又有七座城邦向暹罗宣战：安特卫普、科伦坡、布拉格、迪拜、波哥大、墨尔本、梵蒂冈。回放记录里的城邦名单，几乎就是一张讨伐檄文的落款。</p>
<p>汉军连破四城：第86回合取南邦，第89回合取西沙差那来，第91回合攻入素可泰——兰甘亨失去初始首都，“刘彻现在拥有最多的初始首都(3)”。第95回合，孟沙朗陷落；此后回放数据集里，暹罗的名字再没有新的记录，积分归零。</p>
<p>就在同一段日子里，大汉迎来了第三次黄金时代（第86回合），并接连完成环球剧场、泰姬陵（第86回合）、紫禁城（第90回合）、马丘比丘（第92回合）、大报恩寺塔（第94回合）、新天鹅堡（第95回合）。“神机箭工程”（第98回合）与“海底两万里”（第97回合）也在此期间解锁——前线在打仗，后方的学院与工坊却一刻也没有停。</p>
<p>第85回合，刘彻还抽空“证实了地球是圆形的”。这句话出现在战报里，像是帝国在提醒自己：世界不止眼前这盘棋。</p>
</div>
<blockquote class="pull">“第91回合，素可泰城破。自长安、伦敦之后，大汉手中已有三座文明的初始首都。”</blockquote>
{illustration("ch3", "楼船入江：汉军舰队沿热带河流驶近佛寺之城，塔尖在晨雾中泛着金光。")}
<div class="event-box"><h4>第86–95回合 · 受降录</h4><ul class="events">{capture_items(f3caps)}</ul></div>
{map_figure("map_t091.png", "<b>第91回合 · 公元525年</b>　汉有十七城，积分1755，人口254。红色自关中向西、向北铺开：不列颠诸城在西南，暹罗故地（素可泰、南邦、西沙差那来）在西北，被同一片红色连在一起。")}
</div></section>
''')

# chapter 4
parts.append(f'''<section id="ch4" class="chapter"><div class="wrap"><div class="ch-num">肆</div>
<div class="sec-head"><div class="kicker">CHAPTER IV · 维也纳</div><h2 class="title">十回合，十一城：<span>维也纳的黄昏</span></h2></div>
<div class="ch-meta"><span><b>公元750年 — 公元975年</b></span><span>第 100 — 109 回合</span><span>布雷根茨 · 格拉茨 · 萨尔茨堡 · 维也纳 · 奈梅亨 · 海牙</span></div>
<div class="prose">
<p class="lead">最后一幕来得极快。第100回合，威廉·奥兰治向刘彻宣战；第101回合，玛丽亚·特蕾西亚向刘彻宣战；第105回合，哈伦·拉希德向刘彻宣战。荷兰、奥地利、阿拉伯——三张曾经在贸易协定与科研协议上签过字的面孔，在六回合内相继拔刀。</p>
<p>回放记录里，荷兰与大汉签过研究协议（第44回合）、贸易协定（第47回合）；奥地利与大汉签过贸易协定（第56回合）、研究协议（第75回合）；阿拉伯与大汉签过贸易协定（第47回合）、研究协议（第54回合）。昔日的条约墨迹未干，边境的烽火已经燃起。至于城邦，第100–105回合间，开普敦、安特卫普、科伦坡、撒马尔罕、布拉格、卡霍基亚、迪拜、波哥大、墨尔本、梵蒂冈、苏黎世等连番向荷兰、奥地利、阿拉伯、比布鲁斯乃至大汉宣战；比布鲁斯更在101至105回合间与大汉反复宣战、和谈（回放记录如此）。这是一场外交彻底失控的乱世。</p>
<p>大汉的反击没有任何铺垫。第103回合，布雷根茨陷落；第105回合，格拉茨、萨尔茨堡同日易帜；第106回合，克拉根福；第107回合，因斯布鲁克、林茨；第108回合，维也纳——奥地利首都陷落，“刘彻现在拥有最多的初始首都(4)”。同日，福斯塔特（阿拉伯）、奈梅亨（荷兰）易帜；汉军还攻入开普敦（时属荷兰），回放事件显示该城当回合复归开普敦城邦。第109回合，海牙易帜。</p>
<p>十回合，十一城。算上这期间完成的万国宫（第101回合）、大本钟与蒸汽战车工程（第102回合）、鲁尔工业区（第108回合），大汉在最后十回合里同时打完了三场战争，仍没有让帝国的工地停摆。</p>
</div>
{illustration("ch4", "维也纳的黄昏：阿尔卑斯山麓，汉军铁骑列阵于欧洲古城之前，雪峰映着余晖。")}
<div class="event-box"><h4>第100–109回合 · 受降录</h4><ul class="events">{capture_items(f4caps)}</ul></div>
<blockquote class="pull">“维也纳陷落时，大汉已握有四座初始首都；下一回合，回放记录在海牙易帜处戛然而止。”</blockquote>
{map_figure("map_t109.png", "<b>第109回合 · 公元975年</b>　存档数据点：大汉27城，积分2577，人口419，科技49。红色自关中向西、向北扩张：吞并奥地利故地与荷兰边境诸城，兵锋北抵福斯塔特；回放事件演算至第109回合末，海牙亦已归汉。")}
</div></section>
''')

# finale
parts.append(f'''<section id="finale"><div class="wrap">
<div class="sec-head"><div class="kicker">FINALE · 终章</div><h2 class="title">武帝纪：<span>帝国是怎样炼成的</span></h2>
<div class="sec-sub">第109回合数据点 · 综合国力对比</div></div>
<div class="prose">
<p class="lead">把109回合摊开来看，大汉的曲线几乎是一条不断加速的斜线：积分从16到2577，城市从1到27，人口从1到419，科技从2到49，军事力量从12到146,377。最后十回合尤为陡峭：积分从2000跃至2577，人口从299跃至419，军力从84,076跃至146,377。</p>
<p>与其说这是“武力征服”的胜利，不如说是一个先把地基打得极深、再在收尾时连续出击的帝国。第30、46、86回合的三次黄金时代通告，恰好都踩在扩张的节点上；49项科技与49项政策，让最后的战争具备了碾压性的代差。</p>
</div>
{illustration("finale", "武帝临朝：刘彻立于未央宫高台，俯视凯旋之师与长安城郭，金色夕照倾泻。")}
{chart("chart_han_panels.svg", "大汉六项国力（第0–109回合）。六条曲线没有一条在后期走平——这正是第100回合之后三线反击的底气。")}
{chart("chart_rank_might.svg", "列国军力榜（第109回合数据点）。大汉146,377，列第四；摩洛哥与蒙古双双突破22万，匈人接近17万。大汉是靠更快的科技、人口与土地，而非单纯的兵力堆叠赢得这一局。")}
{chart("chart_rank_score.svg", "列国积分榜（第109回合数据点）。", "dup") if False else ""}
<h3 class="kai" style="font-size:28px;color:var(--gold2);margin:34px 0 8px;font-weight:400">列国终局一览</h3>
{major_table()}
<p class="note">注：暹罗所列为第94回合的末次记录（其后回放数据终止、积分归零）；其余文明数据取自各自最新记录（大多为第109回合数据点）。</p>
<h3 class="kai" style="font-size:28px;color:var(--gold2);margin:38px 0 10px;font-weight:400">列国志</h3>
{rival_cards()}
<div class="epilogue">
<p>一局一百零九个回合的棋。有人修了长城，有人抢了金字塔，有人在草原上为一城反复厮杀；而大汉一边修宫室、开学宫、立法度，一边在最后十个回合里亮出了刀。</p>
<p>观其胜，不在城多，不在兵众，在于它每一回合都同时在做三件事：长人口、长学问、长土地。等到邻居们终于把矛头转向它时，它已经长成了那个“同时打赢三场战争”的庞然大物。</p>
<p>公元975年，海牙易帜；回放记录到此为止。推演至末回合共28城，存档数据点停在27城、2577分、419口、49项科技——武帝纪的第一卷，写到这里。</p>
</div>
</div></section>
''')

# appendix
parts.append(f'''<section id="appendix"><div class="wrap">
<div class="sec-head"><div class="kicker">APPENDIX · 附录</div><h2 class="title">存档实录与方法</h2></div>
<details open><summary>附录一 · 大汉“完成”记录（{len(completions)}条）</summary><div class="details-body">{comp_table()}</div></details>
<details open><summary>附录二 · 大汉建城（{len(foundings)}座）与受降（{len(captures)}座）</summary><div class="details-body">
<div class="two-col"><div>{found_table()}</div><div>{cap_table()}</div></div>
<p class="note">注：受降录中“开普敦”一城，回放事件显示第108回合先归大汉、随后当回合复归开普敦城邦，因此不计入大汉最终据有城市；第109回合末攻取的海牙，未计入存档第109回合数据点的27城。故正文在“数据点”与“回放推演”之间保留两种口径。</p>
</div></details>
<details><summary>附录三 · 外交与都城纪事（含宣战、和谈、条约、失去/保有初始首都）</summary><div class="details-body">{diplo_table()}</div></details>
<details><summary>附录四 · 黄金时代记录</summary><div class="details-body"><ul class="events">{''.join(f'<li><span class="tl-t">第{t}回合<em>{yr(t)}</em></span><span class="tl-e">大汉文明开启了一次黄金时代</span></li>' for t in golden)}</ul></div></details>
<div class="method">
<h3 class="kai" style="font-size:24px;color:var(--gold2);margin:8px 0 10px;font-weight:400">数据与制图说明</h3>
<ul>
<li><b>存档来源：</b><code>E:\\Documents\\My Games\\Sid Meier's Civilization 5\\ModdedSaves\\single\\刘彻_0109 AD-0975.Civ5Save</code>（另有同一回合的 AutoSave）。存档头：回合109，游戏版本 1.0.3.279，皇帝难度，史诗速度，巨大地图，大陆脚本；模组：CIV5MPDLL v69、Super Power – Pillars of Sovereignty v11、Super Power – Unit Expansion v7、大汉帝国 – 刘彻 v10。</li>
<li><b>回放解析：</b>存档正文解压后含 1813 条回放事件（449 条通知、130 条建城、1166 条拓地、48 条易主、8 条宗教、12 条万神殿）。正文中的回合、纪年、城市名、事件原句、受降名单均取自这批事件；纪年由存档文件名与回合推算（第50回合=前500年，第70回合=公元1年，第109回合=公元975年）。</li>
<li><b>数据点：</b>存档内嵌回放数据集：12 个主要文明 + 24 个城邦，共 36 名玩家、27 项指标、最多 110 个回合点。积分、城市、人口、科技、政策、军力、产出、土地等数字均取该数据集；“第109回合数据点”按数据集原值呈现。</li>
<li><b>地图：</b>四幅势力图由回放中的拓地（TilesClaimed）与易主（CityTransferred）事件程序重绘：色块为势力已声明的格子，不是游戏截图；无主之地与海洋未作地形区分，边界为势力范围示意。坐标按《文明5》网格约定（原点在左下、y 向北增大）翻转，故图中北在上，并加指北针。</li>
<li><b>汉家编年：</b>从存档正文中玩家对象（Players[0]）的 ScriptData 解出模组自有事件系统：<code>HANEVT</code>（45 条已触发事件，含甲/乙选择与触发回合）、<code>HANCHRON</code>（战功/事功计数）、<code>HANCHRON_ERA=8</code>、<code>HANCHRON_POL=3,2,7,-1</code>、<code>HANHOU</code>（2 个侯国）、<code>HANBOX=509</code>（8/10 件宝物）、<code>HANVAR</code>，以及 <code>HANCHRON_LOG</code>（200 条年表，已触达模组上限，仅余第 104–109 回合条目）。显示文本与事件名取自模组 <code>HanEventsData.lua / HanChronicleData.lua</code> 及 <code>XML/Text/Han_Events_Text_zh_CN.xml</code> 等文本表；编年功勋按模组公式（含各项上限）计算为 168.5 点，对应纪年索引 8“太始”，与存档 <code>HANCHRON_ERA=8</code> 一致。</li>
<li><b>配图：</b>封面人物画取自大汉模组美术资源 <code>Art/Leaderscene/Han_Diplo.dds</code>（刘彻领袖画）；第1–4章、汉家编年与终章六幅场景插画由本地 ComfyUI 的 <code>Qwen-Image 2.1 文生图 增强</code> 工作流生成（提示词见 <code>data/illustration_prompts.json</code>），属于 AI 艺术再现而非游戏截图；数据地图与统计图由程序绘制。HTML 已把全部图片以 base64 内嵌，可脱离目录单独打开。</li>
<li><b>口径说明：</b>存档第109回合数据点为“第109回合开始时”的状态：大汉27城；回放事件记录到第109回合末，海牙易帜后回放推演为28城。开普敦按回放事件最终归属城邦。暹罗在第95回合后无新数据，积分归零。军力为回放数据集口径（Might），不代表实际单位数量。</li>
</ul>
</div>
</div></section>
</main>
<footer><div class="wrap"><div>大汉战报 · 武帝纪 · 第109回合（公元975年）</div><div>据存档回放实录整理 · 数据地图与统计图由程序绘制</div></div></footer>
<div class="lightbox"><img src="" alt=""></div>
<button class="to-top" title="回到顶部">↑</button>
<script>{JS}</script>
</body></html>
''')

html_text = "".join(parts)
out_path = os.path.join(OUT, "大汉战报_第109回合.html")
with open(out_path, "w", encoding="utf-8") as f:
    f.write(html_text)
print("wrote", out_path, len(html_text), "chars")

# quick sanity checks
for token in ["{", "}"]:
    pass
print("foundings", len(foundings), "captures", len(captures), "completions", len(completions), "golden", golden)
print("wars by han", wars_by_han)
print("wars on han", wars_on_han)
print("peaces", peaces_han)

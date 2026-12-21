# -*- coding: utf-8 -*-
"""Decode the Han mod's own ScriptData (HanEvents / HanChronicle) from the turn-109 save."""
import os, re, json, xml.etree.ElementTree as ET

BASE = os.path.dirname(os.path.abspath(__file__))
MOD = r"D:\Civ5Projects\Civilizations\Han_Liuche\大汉帝国 - 刘彻"
TEXT_DIR = os.path.join(MOD, "XML", "Text")
ROOT = os.path.dirname(BASE)
SD_PATH = os.path.join(ROOT, "data", "han_scriptdata_t109.txt")

# ---------------- text keys ----------------
TEXT = {}
for fn in os.listdir(TEXT_DIR):
    if not fn.endswith("_zh_CN.xml"):
        continue
    try:
        root = ET.parse(os.path.join(TEXT_DIR, fn)).getroot()
    except Exception as e:
        print("parse error", fn, e)
        continue
    for row in root.iter("Row"):
        tag = row.attrib.get("Tag")
        tx = row.find("Text")
        if tag and tx is not None and tx.text is not None:
            TEXT[tag] = tx.text


def strip_tags(s):
    if s is None:
        return ""
    s = s.replace("[NEWLINE]", "\n")
    s = re.sub(r"\[/?(?:COLOR|ICON)[^\]]*\]", "", s)
    return s.strip()


def T(tag):
    return TEXT.get(tag, "")


# ---------------- event definitions from Lua ----------------
lua = open(os.path.join(MOD, "UI", "HanEventsData.lua"), encoding="utf-8").read()
ev_defs = re.findall(r'\{\s*id\s*=\s*"([A-Z0-9]+)",\s*era\s*=\s*(\d+),\s*trig\s*=\s*"([A-Z0-9_]+)"', lua)
print("event defs", len(ev_defs))

# ---------------- counters / era constants ----------------
ERAS = [
    ("建元", 0), ("元光", 24), ("元朔", 42), ("元狩", 60), ("元鼎", 80), ("元封", 102),
    ("太初", 120), ("天汉", 140), ("太始", 160), ("征和", 180), ("后元", 208),
]
COUNTER_DEFS = {
    "WAR_HOU": dict(points=4, cap=7, label="封侯"),
    "WAR_CITY": dict(points=1, cap=30, label="取城"),
    "WAR_ELITE": dict(points=2, cap=20, label="精锐"),
    "WAR_LEVEL": dict(points=1, cap=40, label="等级"),
    "SVC_WONDER": dict(points=1, cap=45, overflowPoints=0.3, label="世界奇观"),
    "SVC_NWONDER": dict(points=0.5, cap=12, label="国家奇观"),
    "SVC_ALLY": dict(points=1, cap=16, label="城邦盟友"),
    "SVC_GP": dict(points=1, cap=25, label="伟人"),
    "SVC_CITY": dict(points=1, cap=12, label="建城"),
    "SVC_EVENT": dict(points=0.5, cap=53, label="编年事件"),
}

# ---------------- ScriptData parse ----------------
s = open(SD_PATH, encoding="utf-8").read()


def block(prefix):
    a = s.find(prefix)
    if a < 0:
        return None
    b = s.find("#", a + len(prefix))
    if b < 0:
        return None
    return s[a + len(prefix):b]


def seg(prefix):
    m = re.search(r"(?:^|;)" + re.escape(prefix) + r"=([^;]*)", s)
    return m.group(1) if m else None


done = []
body = block("HANEVT=") or ""
for rec in body.split(";"):
    rec = rec.strip()
    if not rec:
        continue
    m = re.match(r"^(\w+):(\d+):(\d+)$", rec)
    if m:
        done.append(dict(id=m.group(1), opt=int(m.group(2)), turn=int(m.group(3))))

queue = []
qbody = block("HANEVTQ=") or ""
queue = [x for x in qbody.split(";") if x]

var = {}
vbody = block("HANVAR=") or ""
for k, v in re.findall(r"([A-Za-z0-9_]+)=(-?\d+)", vbody):
    var[k] = int(v)

counters = {}
for kv in (seg("HANCHRON") or "").split(","):
    if "=" in kv:
        k, v = kv.split("=", 1)
        counters[k] = float(v) if "." in v else int(v)

# points
war, svc = [], []
for k, d in COUNTER_DEFS.items():
    cnt = counters.get(k, 0)
    if k == "SVC_WONDER":
        pts = min(cnt, d["cap"]) * d["points"] + max(cnt - d["cap"], 0) * d.get("overflowPoints", 0)
    else:
        pts = min(cnt, d["cap"]) * d["points"]
    row = dict(key=k, label=d["label"], count=cnt, cap=d["cap"], points=d["points"], pts=pts)
    (war if k.startswith("WAR_") else svc).append(row)
total = sum(r["pts"] for r in war) + sum(r["pts"] for r in svc)
era_idx = 0
for i, (name, th) in enumerate(ERAS):
    if total >= th:
        era_idx = i
cur_era = ERAS[era_idx]
next_era = ERAS[era_idx + 1] if era_idx + 1 < len(ERAS) else None

# policies
pol_raw = (seg("HANCHRON_POL") or "").split(",")
pol_slots = []
for v in pol_raw:
    v = v.strip()
    if v == "":
        continue
    idx = int(v)
    name = strip_tags(T(f"TXT_KEY_HAN_CHRON_POLICY_{idx}")) if idx >= 0 else ""
    pol_slots.append(dict(idx=idx, name=name))
polbase = seg("HANCHRON_POLBASE")

# treasures
mask = int(seg("HANBOX") or 0)
# id -> text n from HanRelics.lua DEFS
rel_lua = open(os.path.join(MOD, "UI", "HanRelics.lua"), encoding="utf-8").read()
rel_ids = re.findall(r'\{\s*id\s*=\s*"(T\d+)",\s*n\s*=\s*(\d+)', rel_lua)
relics = []
for rid, n in rel_ids:
    bit = (mask >> (int(rid[1:]) - 1)) & 1
    name = strip_tags(T(f"TXT_KEY_HAN_OVW_RELIC_{n}"))
    relics.append(dict(id=rid, n=int(n), name=name, owned=bool(bit)))
owned_relics = [r for r in relics if r["owned"]]
missing_relics = [r for r in relics if not r["owned"]]
print("relics", len(owned_relics), "of", len(relics), "mask", mask)
for r in relics:
    print("  ", r["id"], r["name"], r["owned"])

# fiefs
fiefs = []
hbody = seg("HANHOU") or ""
hbody = hbody[2:] if hbody[:2].isdigit() and "," in hbody[:4] else hbody
# Actual format: "slot,countyKey,junKey,x,y,founder,ftype,state,lost|slot,..."
if hbody and not re.match(r"^\d+,TXT_KEY", hbody):
    # starts with count? inspect
    pass
raw_hou = seg("HANHOU") or ""
# split on | that separates records; first record starts with slot number (e.g. "2,TXT_KEY...")
parts = raw_hou.split("|")
# If first part doesn't parse because of a leading count, strip a leading number + comma?
for i, part in enumerate(parts):
    m = re.match(r"^(\d+),([^,]*),([^,]*),(-?\d+),(-?\d+),(-?\d+),(-?\d+),([A-Za-z_]*),(-?\d+)$", part)
    if not m:
        # try stripping leading count from first part
        m2 = re.match(r"^\d+,(\d+),([^,]*),([^,]*),(-?\d+),(-?\d+),(-?\d+),(-?\d+),([A-Za-z_]*),(-?\d+)$", part)
        if m2:
            g = m2.groups()
            slot, cty, jun, x, y = g[0], g[1], g[2], g[3], g[4]
            founder, ftype, state, lost = g[5], g[6], g[7], g[8]
        else:
            print("fief parse fail:", part)
            continue
    else:
        slot, cty, jun, x, y, founder, ftype, state, lost = m.groups()
    fiefs.append(dict(
        slot=int(slot), county=strip_tags(T(cty)) if cty else "", jun=strip_tags(T(jun)) if jun else "",
        x=int(x), y=int(y), founder=int(founder), founderType=int(ftype), state=state, lostTurn=int(lost),
        countyKey=cty, junKey=jun))

# log
log_raw = seg("HANCHRON_LOG") or ""
log = []
for rec in log_raw.split("|"):
    if not rec:
        continue
    p = rec.split(":", 4)
    if len(p) < 4:
        continue
    kind, turn, era, a = p[0], int(p[1]), int(p[2]), p[3]
    b = p[4] if len(p) > 4 else ""
    if kind == "M":
        if "~" in b:
            lv, name = b.split("~", 1)
        else:
            lv, name = b, ""
        log.append(dict(kind="M", turn=turn, era=era, key=a, lv=int(lv) if lv.isdigit() else lv,
                        name=strip_tags(name), raw=rec))
    else:
        log.append(dict(kind=kind, turn=turn, era=era, key=a, name=strip_tags(b), raw=rec))

log_counts = {}
for r in log:
    log_counts[r["kind"]] = log_counts.get(r["kind"], 0) + 1
mil = [r for r in log if r["kind"] == "M" and r["key"] == "MIL"]
wu = [r for r in log if r["kind"] == "M" and r["key"] == "WU"]
mil_max = {}
for r in mil:
    if isinstance(r["lv"], int):
        cur = mil_max.get(r["name"])
        if cur is None or r["lv"] > cur:
            mil_max[r["name"]] = r["lv"]
wu_names = sorted({r["name"] for r in wu})

# events decode
done_by_id = {d["id"]: d for d in done}


def event_text(id_):
    return dict(
        poemname=strip_tags(T(f"TXT_KEY_HAN_EVT_{id_}_POEMNAME")),
        title=strip_tags(T(f"TXT_KEY_HAN_EVT_{id_}_TITLE")),
        era=strip_tags(T(f"TXT_KEY_HAN_EVT_{id_}_ERA")),
        src=strip_tags(T(f"TXT_KEY_HAN_EVT_{id_}_SRC")),
        poem=strip_tags(T(f"TXT_KEY_HAN_EVT_{id_}_POEM")),
        trig=strip_tags(T(f"TXT_KEY_HAN_EVT_{id_}_TRIG")),
        a_phrase=strip_tags(T(f"TXT_KEY_HAN_EVT_{id_}_A_PHRASE")),
        b_phrase=strip_tags(T(f"TXT_KEY_HAN_EVT_{id_}_B_PHRASE")),
        a_tip=strip_tags(T(f"TXT_KEY_HAN_EVT_{id_}_A_TIP")),
        b_tip=strip_tags(T(f"TXT_KEY_HAN_EVT_{id_}_B_TIP")),
    )


events_done = []
for d in done:
    t = event_text(d["id"])
    opt = d["opt"]
    events_done.append(dict(
        id=d["id"], opt=opt, turn=d["turn"], opt_label=("甲" if opt == 1 else "乙" if opt == 2 else str(opt)),
        choice=(t["a_phrase"] if opt == 1 else t["b_phrase"] if opt == 2 else ""),
        tip=(t["a_tip"] if opt == 1 else t["b_tip"] if opt == 2 else ""),
        **t))
events_done.sort(key=lambda e: (e["turn"], e["id"]))
all_ids = [e[0] for e in ev_defs]
events_missing = []
for id_, era, trig in ev_defs:
    if id_ not in done_by_id:
        t = event_text(id_)
        events_missing.append(dict(id=id_, era_idx=int(era), trig_key=trig, **t))

out = dict(
    source="t109_manual body -> Player[0]:GetScriptData()",
    counters=counters,
    war=war, svc=svc, points_total=total,
    era_index=era_idx, era_name=cur_era[0], era_threshold=cur_era[1],
    next_era=(dict(name=next_era[0], threshold=next_era[1], need=round(next_era[1] - total, 2)) if next_era else None),
    eras=[dict(name=n, threshold=t, reached=(total >= t), current=(i == era_idx),
               history=strip_tags(T(f"TXT_KEY_HAN_CHRON_HIST_{i}"))) for i, (n, t) in enumerate(ERAS)],
    era_saved=seg("HANCHRON_ERA"),
    policies=pol_slots, policy_base=polbase,
    relics=relics, owned_relics=owned_relics, missing_relics=missing_relics, relic_mask=mask,
    fiefs=fiefs,
    var=var, queue=queue,
    events_done=events_done, events_missing=events_missing, event_defs=[dict(id=a, era=b, trig=c) for a, b, c in ev_defs],
    log_total=len(log), log_counts=log_counts,
    log_non_m=[r for r in log if r["kind"] != "M"],
    log_m_summary=dict(total=len(mil) + len(wu), mil=len(mil), wu=len(wu),
                       top=[dict(name=n, lv=lv) for n, lv in sorted(mil_max.items(), key=lambda kv: -kv[1])[:12]],
                       wu_names=wu_names),
    log_capped_at=200,
)
out_path = os.path.join(ROOT, "data", "han_chronicle.json")
json.dump(out, open(out_path, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("wrote", out_path)
print("done", len(events_done), "missing", len(events_missing))
print("points", total, "era", cur_era, "next", next_era)
print("fiefs", fiefs)
print("log counts", log_counts, "nonM", len(out["log_non_m"]))
print("policies", pol_slots)
print("missing events:", [(e["id"], e["poemname"], e["title"]) for e in events_missing])
print("var", var)

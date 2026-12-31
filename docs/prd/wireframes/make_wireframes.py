"""Draws the wireframes for the feature PRDs (docs/prd/F*.md) in the app's own look.

Run: python docs/prd/wireframes/make_wireframes.py   (needs Pillow for the photos)

Colours come from app/lib/core/theme.dart (LokmaColors): white ground, near-black
buttons, one orange accent, peach for anything the AI says. Dish photos are the
demo photos in scripts/demo-photos (credits in CREDITS.md there), shrunk and
embedded so each SVG stands alone. Text is Hebrew, right-aligned (RTL).
The PDF (build_pdf.py) loads IBM Plex from app/assets/fonts; on its own an SVG
falls back to Arial. Each phone is 300x600.
"""
import base64
import io
from pathlib import Path
from xml.sax.saxutils import escape

from PIL import Image

OUT = Path(__file__).parent
PHOTOS = OUT.parents[2] / "scripts" / "demo-photos"
W, H = 300, 600

# LokmaColors (app/lib/core/theme.dart)
INK = "#141414"
ACCENT = "#EA580C"
ACCENT_DEEP = "#C2410C"
AI_TINT = "#FFE8D4"
AI_SOFT = "#FFF1E6"
AI_INK = "#7C2D12"
MUTED = "#5C5C5C"
LINE = "#E3E3E3"
FIELD = "#FAFAFA"
CHIP = "#F2F2F2"
PANEL = "#F7F7F7"
SAFE, SAFE_TINT, SAFE_INK = "#067647", "#ECFDF3", "#05603A"
WARN, WARN_TINT, WARN_LINE, WARN_INK = "#B42318", "#FEF0EF", "#F8C9C4", "#912018"
FONT = "font-family=\"'IBM Plex Sans Hebrew', 'IBM Plex Sans Arabic', Arial, sans-serif\""

_photo_cache: dict[str, str] = {}


def photo_uri(name: str) -> str:
    """A small JPEG of a demo photo as a data URI (about 10 KB)."""
    if name not in _photo_cache:
        im = Image.open(PHOTOS / f"{name}.jpg").convert("RGB")
        im.thumbnail((260, 260))
        buf = io.BytesIO()
        im.save(buf, "JPEG", quality=72, optimize=True)
        _photo_cache[name] = "data:image/jpeg;base64," + base64.b64encode(buf.getvalue()).decode()
    return _photo_cache[name]


class Phone:
    _clip = 0

    def __init__(self, x=0, title="", back=False):
        self.x, self.parts = x, []
        self.rect(0, 0, W, H, r=30, fill="#fff", stroke="#D4D4D4", sw=1.5)
        self.text(W - 18, 32, title, size=16, bold=True)
        if back:
            self.text(18, 32, "→", size=16, anchor="start")
        self.line(0, 46, W, 46)

    # -- primitives ---------------------------------------------------------
    def rect(self, x, y, w, h, r=12, fill="#fff", stroke=LINE, sw=1, dash=False, shadow=False):
        d = " stroke-dasharray='5 4'" if dash else ""
        s = " filter='url(#sh)'" if shadow else ""
        self.parts.append(
            f"<rect x='{self.x + x}' y='{y}' width='{w}' height='{h}' rx='{r}' "
            f"fill='{fill}' stroke='{stroke}' stroke-width='{sw}'{d}{s}/>"
        )

    def line(self, x1, y1, x2, y2, color=LINE):
        self.parts.append(f"<line x1='{self.x + x1}' y1='{y1}' x2='{self.x + x2}' y2='{y2}' stroke='{color}'/>")

    def text(self, x, y, s, size=12, bold=False, color=INK, anchor="end", weight=None):
        w = weight or ("700" if bold else "400")
        # With direction='rtl', SVG reads start/end from the right: flip them so
        # "end" keeps meaning "the text ends at x" (right-aligned Hebrew).
        anchor = {"end": "start", "start": "end"}.get(anchor, anchor)
        self.parts.append(
            f"<text x='{self.x + x}' y='{y}' font-size='{size}' fill='{color}' font-weight='{w}' "
            f"text-anchor='{anchor}' direction='rtl' {FONT}>{escape(s)}</text>"
        )

    # -- app widgets --------------------------------------------------------
    def card(self, x, y, w, h, r=14, stroke=LINE, sw=1):
        self.rect(x, y, w, h, r=r, stroke=stroke, sw=sw, shadow=True)

    def button(self, x, y, w, h, label, kind="primary", size=12):
        fill, stroke, color = {
            "primary": (INK, INK, "#fff"),
            "outline": ("#fff", LINE, INK),
            "ai": (AI_TINT, AI_TINT, AI_INK),
            "safe": (SAFE_TINT, SAFE_TINT, SAFE_INK),
            "warn": ("#fff", WARN_LINE, WARN_INK),
        }[kind]
        self.rect(x, y, w, h, r=h / 2, fill=fill, stroke=stroke)
        self.text(x + w / 2, y + h / 2 + size / 3 + 1, label, size=size, bold=True, color=color, anchor="middle")

    def chip(self, x, y, w, label, on=False, h=24, ai=False):
        if ai:
            self.rect(x, y, w, h, r=h / 2, fill=AI_SOFT, stroke=AI_TINT)
            color = AI_INK
        else:
            self.rect(x, y, w, h, r=h / 2, fill=INK if on else CHIP, stroke=INK if on else CHIP)
            color = "#fff" if on else INK
        self.text(x + w / 2, y + h / 2 + 4, label, size=11, weight="600", color=color, anchor="middle")

    def field(self, x, y, w, h, label, value=""):
        self.rect(x, y, w, h, r=10, fill=FIELD)
        if value:
            self.text(x + w - 12, y + 14, label, size=9, color=MUTED)
            self.text(x + w - 12, y + h - 9, value, size=12)
        else:
            self.text(x + w - 12, y + h / 2 + 4, label, color=MUTED)

    def photo(self, x, y, w, h, name, r=10):
        Phone._clip += 1
        cid = f"c{Phone._clip}"
        X = self.x + x
        self.parts.append(
            f"<clipPath id='{cid}'><rect x='{X}' y='{y}' width='{w}' height='{h}' rx='{r}'/></clipPath>"
            f"<image href='{photo_uri(name)}' x='{X}' y='{y}' width='{w}' height='{h}' "
            f"preserveAspectRatio='xMidYMid slice' clip-path='url(#{cid})'/>"
        )

    def nav(self, active=0):
        self.line(0, 548, W, 548)
        for i, label in enumerate(["בית", "שאל AI", "ההזמנות שלי", "חשבון"]):
            cx = W - 38 - i * 75
            color = ACCENT if i == active else MUTED
            self.parts.append(f"<circle cx='{self.x + cx}' cy='566' r='6' fill='none' stroke='{color}' stroke-width='1.6'/>")
            self.text(cx, 588, label, size=9, weight="600" if i == active else "400", color=color, anchor="middle")

    def svg(self):
        return "".join(self.parts)


def defs(uid: str) -> str:
    return (f"<defs><filter id='sh-{uid}' x='-10%' y='-10%' width='120%' height='130%'>"
            "<feDropShadow dx='0' dy='2' stdDeviation='3' flood-color='#000' flood-opacity='0.07'/></filter>"
            f"<marker id='ar-{uid}' markerWidth='10' markerHeight='8' refX='9' refY='4' orient='auto'>"
            f"<path d='M0,0 L10,4 L0,8 z' fill='{MUTED}'/></marker></defs>")


def save(name, phones, width=None, caption=""):
    """Writes one SVG. Ids get the file name in them: the PDF puts all SVGs in one page."""
    uid = name.split(".")[0]
    width = width or max(p.x for p in phones) + W + 10
    h = H + (30 if caption else 10)
    body = "".join(p.svg() for p in phones)
    body = body.replace("url(#sh)", f"url(#sh-{uid})").replace("id='c", f"id='{uid}-c").replace("url(#c", f"url(#{uid}-c")
    cap = (f"<text x='{width / 2}' y='{H + 22}' font-size='12' fill='{MUTED}' text-anchor='middle' "
           f"direction='rtl' {FONT}>{escape(caption)}</text>") if caption else ""
    (OUT / name).write_text(
        f"<svg xmlns='http://www.w3.org/2000/svg' width='{width}' height='{h}' viewBox='-5 -5 {width + 5} {h + 5}'>"
        f"{defs(uid)}{body}{cap}</svg>", encoding="utf-8")


# F1: Ask AI ------------------------------------------------------------------
p = Phone(title="שאל AI")
p.rect(16, 58, 268, 26, r=13, fill=SAFE_TINT, stroke=SAFE_TINT)
p.text(272, 75, "✓ כל תשובה נבדקת מול: גלוטן.", size=11, color=SAFE_INK)
p.rect(118, 94, 166, 34, r=17, fill=INK, stroke=INK)
p.text(272, 116, "משהו קליל עד 40 שקל", color="#fff")
p.rect(16, 138, 268, 64, r=14, fill=AI_TINT, stroke=AI_TINT)
p.text(272, 158, "✦ הבנתי שמחפשים:", bold=True, color=AI_INK)
for i, t in enumerate(["עד 40 ₪", "קליל", "בלי גלוטן"]):
    p.chip(206 - i * 78, 168, 70, t, ai=True)
p.text(284, 222, "הסתרתי 2 מנות עם גלוטן, כי אתה נמנע מזה.", size=10, color=MUTED)
p.text(284, 244, "מצאתי 3 מנות", bold=True)
results = [("fattoush", "פתוש", "בית הסת' האלה", 32, 5, "קליל"),
           ("lentil_soup", "מרק עדשים", "מטבח אום ג'ריס", 28, 4, "קליל · צמחוני"),
           ("warak_enab", "עלי גפן", "מטבח אום ג'ריס", 38, 3, "צמחוני")]
for i, (ph, name, kit, price, left, why) in enumerate(results):
    y = 254 + i * 80
    p.card(16, y, 268, 72)
    p.photo(24, y + 8, 56, 56, ph)
    p.text(272, y + 22, name, bold=True)
    p.text(272, y + 40, f"{kit} · ₪{price} · נשארו {left}", size=10, color=MUTED)
    p.text(272, y + 60, f"✓ {price} ₪ בתקציב · {why}", size=10, weight="600", color=SAFE)
for i, t in enumerate(["קליל ובריא", "ביתי ומשביע", "מתוק בלי אגוזים"]):
    p.chip(196 - i * 90, 500, 84, t, ai=True, h=28)
p.rect(70, 540, 214, 44, r=22, fill=FIELD)
p.text(270, 567, "כתבו כמו שמדברים עם חבר", color=MUTED)
p.button(16, 540, 46, 44, "➤")
save("f1-ai-search.svg", [p])

# F2: Cart --------------------------------------------------------------------
p = Phone(title="הסל שלך", back=True)
p.text(284, 70, "ממטבח אום ג'ריס · מחר", color=MUTED)
p.rect(16, 80, 268, 46, r=12, fill=WARN_TINT, stroke=WARN_LINE)
p.text(272, 99, "מסחן: יש בו אגוזי עץ,", size=11, bold=True, color=WARN_INK)
p.text(272, 116, "שאתה נמנע מהם.", size=11, color=WARN_INK)
p.button(24, 92, 86, 24, "להסיר מהסל", kind="warn", size=11)
for i, (ph, name, price) in enumerate([("maqluba", "מקלובה עם עוף", 55), ("musakhan", "מסחן", 60)]):
    y = 136 + i * 62
    p.card(16, y, 268, 54)
    p.photo(240, y + 7, 40, 40, ph, r=8)
    p.text(230, y + 22, name, bold=True)
    p.text(230, y + 40, f"₪{price}", size=11, color=MUTED)
    p.button(24, y + 15, 24, 24, "+", kind="outline")
    p.text(64, y + 31, "1", bold=True, anchor="middle")
    p.button(80, y + 15, 24, 24, "−", kind="outline")
p.text(284, 278, "איך לקבל?", bold=True)
p.button(150, 288, 134, 32, "איסוף מהמטבח")
p.button(16, 288, 128, 32, "משלוח (+15 ₪)", kind="outline")
p.field(16, 330, 268, 38, "כתובת למשלוח")
p.field(16, 376, 268, 38, "הערה למטבח (לא חובה)")
p.rect(16, 422, 268, 78, r=12, fill=PANEL, stroke=PANEL)
for i, (a, b) in enumerate([("אוכל", "₪115"), ("משלוח", "₪0"), ('סה"כ', "₪115")]):
    p.text(272, 442 + i * 22, a, bold=(i == 2), color=INK if i == 2 else MUTED)
    p.text(28, 442 + i * 22, b, bold=(i == 2), anchor="start")
p.text(150, 522, "תשלום במזומן או ב-Bit באיסוף", size=11, color=MUTED, anchor="middle")
p.button(16, 536, 268, 48, "הזמנה · ₪115", size=14)
save("f2-cart.svg", [p])

# F3: Nearby kitchens + kitchen page -------------------------------------------
a = Phone(x=320, title="לוקמה")
a.text(284, 72, "מטבחים קרובים אליך", size=14, bold=True)
a.chip(16, 56, 90, "📍 נצרת ▾")
kitchens = [("maqluba", "מטבח אום ג'ריס", 4.8, 1.2, 4),
            ("mujaddara", "בית הסת' האלה", 4.6, 2.4, 4),
            ("knafeh", "חלוויאת סמא", 4.9, 3.1, 2)]
for i, (ph, name, rating, km, n) in enumerate(kitchens):
    y = 90 + i * 70
    a.card(16, y, 268, 60)
    a.photo(228, y + 7, 46, 46, ph)
    a.text(218, y + 25, name, bold=True)
    a.text(218, y + 45, f"★{rating} · {km} ק״מ · {n} מנות", size=11, color=MUTED)
a.text(150, 326, "מצב ריק:", size=11, color=MUTED, anchor="middle")
a.rect(16, 336, 268, 78, r=14, fill=PANEL, stroke=LINE, dash=True)
a.text(150, 362, "אין מטבחים פתוחים כרגע ברדיוס 10 ק״מ.", size=11, anchor="middle")
a.button(88, 374, 124, 28, "הרחבה ל־25 ק״מ", kind="outline", size=11)
a.text(150, 446, "לחיצה על מטבח ← דף מטבח", size=11, color=ACCENT_DEEP, anchor="middle")
a.nav(active=0)
b = Phone(x=0, title="דף מטבח", back=True)
b.photo(16, 56, 268, 96, "maqluba", r=14)
b.text(284, 176, "מטבח אום ג'ריס", size=16, bold=True)
b.text(284, 196, "★4.8 (37) · 1.2 ק״מ", color=MUTED)
b.text(284, 216, "אוכל ביתי מהמטבח של סבתא, כל יום משהו אחר.", size=10, color=MUTED)
b.text(284, 242, "תפריט היום", bold=True)
for i, (ph, name, price, left) in enumerate([("maqluba", "מקלובה עם עוף", 55, 6), ("mujaddara", "מג'דרה", 40, 4)]):
    y = 252 + i * 64
    b.card(16, y, 268, 56)
    b.photo(232, y + 7, 42, 42, ph, r=8)
    b.text(222, y + 23, name, bold=True)
    b.text(222, y + 42, f"₪{price} · נשארו {left}", size=11, color=MUTED)
    b.button(24, y + 16, 26, 26, "+")
b.text(284, 404, "ביקורות", bold=True)
for i, (stars, t) in enumerate([("★★★★★", "טעים מאוד, בדיוק כמו בבית!"), ("★★★★☆", "מנות גדולות, היה חם.")]):
    y = 414 + i * 56
    b.rect(16, y, 268, 48, r=12, fill=PANEL, stroke=PANEL)
    b.text(272, y + 20, stars, size=11, color=ACCENT)
    b.text(272, y + 38, t, size=11, color=MUTED)
b.button(16, 540, 268, 44, "לסל · 2 מנות · ₪95", size=13)
save("f3-kitchens.svg", [b, a])

# F4: Dish editor -------------------------------------------------------------
p = Phone(title="מנה חדשה", back=True)
p.photo(16, 54, 268, 60, "maqluba")
p.text(150, 129, "מנות עם תמונה אמיתית מוזמנות יותר", size=10, color=MUTED, anchor="middle")
p.field(16, 142, 268, 38, "שם המנה", "מקלובה עם עוף")
p.field(16, 186, 268, 38, "רכיבים", "אורז, עוף, חציל, שקדים")
p.button(16, 232, 268, 32, "✦ תכתוב לי תיאור ותציע מחיר", kind="ai")
p.rect(16, 270, 268, 46, r=12, fill=AI_SOFT, stroke=AI_TINT)
p.text(272, 288, "מחיר מוצע: ₪45–₪60", size=11, bold=True, color=AI_INK)
p.text(272, 306, "מנות דומות באזור נמכרות בערך ב-₪50", size=10, color=AI_INK)
p.field(16, 322, 268, 42, "תיאור", "מקלובה ביתית הפוכה עם עוף וחציל מטוגן...")
p.field(184, 370, 100, 36, "מחיר ₪", "55")
p.text(284, 426, "קטגוריות", bold=True)
for i, t in enumerate(["עוף", "ביתי", "משביע"]):
    p.chip(226 - i * 64, 434, 58, t, on=(i < 2), h=22)
p.rect(16, 464, 268, 92, r=12, fill="#fff", stroke=ACCENT, sw=1.5)
p.text(272, 482, "אלרגנים", bold=True)
p.text(222, 482, "✦ ה-AI הציע. בדקי ואשרי בעצמך.", size=9, color=AI_INK)
for i, t in enumerate(["גלוטן", "אגוזים", "חלב", "ביצים"]):
    p.chip(222 - i * 64, 492, 56, t, on=(i < 2), h=22)
p.rect(256, 528, 16, 16, r=4, stroke="#A3A3A3", sw=1.5)
p.text(248, 541, "אני מאשרת שרשימת האלרגנים נכונה ומלאה", size=10, bold=True)
p.button(16, 562, 268, 30, "שמירה")
save("f4-dish-editor.svg", [p])

# F5: Order states diagram ----------------------------------------------------
parts = []


def node(x, y, label, kind="step"):
    fill, stroke, color = {
        "step": ("#fff", INK, INK),
        "start": (AI_SOFT, ACCENT, ACCENT_DEEP),
        "done": (SAFE_TINT, SAFE, SAFE_INK),
        "stop": (WARN_TINT, WARN, WARN_INK),
    }[kind]
    sw = 1.5 if kind in ("step", "start") else 2.5
    parts.append(f"<rect x='{x}' y='{y}' width='120' height='40' rx='20' fill='{fill}' "
                 f"stroke='{stroke}' stroke-width='{sw}'/>")
    parts.append(f"<text x='{x + 60}' y='{y + 25}' font-size='13' fill='{color}' text-anchor='middle' direction='rtl' "
                 f"{FONT} font-weight='700'>{escape(label)}</text>")


def arrow(x1, y1, x2, y2, label="", lx=None, ly=None, uid="f5-order-states"):
    parts.append(f"<line x1='{x1}' y1='{y1}' x2='{x2}' y2='{y2}' stroke='{MUTED}' stroke-width='1.5' "
                 f"marker-end='url(#ar-{uid})'/>")
    if label:
        parts.append(f"<text x='{lx if lx is not None else (x1 + x2) / 2}' y='{ly if ly is not None else (y1 + y2) / 2 - 6}' "
                     f"font-size='11' fill='{MUTED}' text-anchor='middle' direction='rtl' {FONT}>{escape(label)}</text>")


node(500, 30, "נשלחה", "start")
node(500, 150, "אושרה")
node(500, 270, "מוכנה לאיסוף")
node(500, 390, "נאספה", "done")
node(240, 30, "נדחתה", "stop")
node(240, 270, "בוטלה", "stop")
arrow(560, 70, 560, 148, "טבחית: אישור", 612, 112)
arrow(560, 190, 560, 268, "טבחית: מוכן ✓", 614, 232)
arrow(560, 310, 560, 388, "טבחית: הלקוח אסף", 624, 352)
arrow(498, 50, 362, 50, "טבחית: דחייה")
arrow(498, 290, 362, 290, "טבחית: הלקוח לא הגיע", 430, 282)
arrow(510, 180, 340, 270, "טבחית: ביטול", 420, 214)
arrow(520, 70, 330, 268, "לקוח: ביטול", 395, 150)
parts.append(f"<text x='360' y='470' font-size='11' fill='{MUTED}' text-anchor='middle' direction='rtl' {FONT}>"
             "ירוק/אדום = מצב סיום. מנות חוזרות לתפריט רק בדחייה או בביטול לפני \"מוכנה\".</text>")
(OUT / "f5-order-states.svg").write_text(
    "<svg xmlns='http://www.w3.org/2000/svg' width='700' height='490' viewBox='0 0 700 490'>"
    + defs("f5-order-states")
    + "<g transform='translate(-60,0)'>" + "".join(parts) + "</g></svg>",
    encoding="utf-8")

# F5: Kitchen orders list -----------------------------------------------------
p = Phone(title="המטבח שלי · הזמנות")
for i, (lab, val) in enumerate([("הזמנות היום", "5"), ("הכנסה צפויה", "₪420")]):
    x = 152 - i * 136
    p.rect(x, 56, 132, 56, r=12, fill=PANEL, stroke=PANEL)
    p.text(x + 120, 78, lab, size=11, color=MUTED)
    p.text(x + 120, 102, val, size=18, bold=True)
p.text(284, 138, "הזמנות חדשות (1)", bold=True)
p.card(16, 148, 268, 112, stroke=ACCENT, sw=1.5)
p.chip(24, 156, 44, "חדש", ai=True, h=20)
p.text(272, 170, "#1042 · סאמי · מחר", bold=True)
p.text(272, 190, "2× מקלובה, 1× פתוש", size=11, color=MUTED)
p.text(272, 208, "איסוף מהמטבח · ₪135", size=11, color=MUTED)
p.button(152, 220, 120, 30, "אישור")
p.button(26, 220, 120, 30, "דחייה", kind="outline")
p.text(284, 286, "בהכנה (2)", bold=True)
for i, (num, who, item) in enumerate([("1038", "רנא", "1× כובה"), ("1039", "ג'ורג'", "2× מג'דרה")]):
    y = 296 + i * 96
    p.card(16, y, 268, 86)
    p.text(272, y + 22, f"#{num} · {who} · היום", bold=True)
    p.text(272, y + 42, item, size=11, color=MUTED)
    p.button(152, y + 50, 120, 28, "מוכן ✓")
    p.button(26, y + 50, 120, 28, "לכתוב ללקוח", kind="outline")
p.text(284, 504, "הסתיימו (4) ▾", bold=True, color=MUTED)
save("f5-kitchen-orders.svg", [p])

# F6: Forecast ----------------------------------------------------------------
p = Phone(title="המטבח שלי · תחזית")
p.text(284, 78, "מה להכין ליום שלישי?", size=15, bold=True)
rows = [("maqluba", "מקלובה: להכין 7 מנות", "באותו יום בשבועות הקודמים מכרת בממוצע 6", None),
        ("fattoush", "פתוש: להכין 11 מנות", "באותו יום מכרת בממוצע 9.5 · נשארות בממוצע 2", None),
        ("kubbeh", "כובה: להכין 3 מנות", "בממוצע את מוכרת 2.4 ביום · הערכה ראשונית", "done")]
for i, (ph, t, s, st) in enumerate(rows):
    y = 92 + i * 92
    p.card(16, y, 268, 82)
    p.photo(238, y + 10, 36, 36, ph, r=8)
    p.text(228, y + 24, t, bold=True)
    p.text(228, y + 42, s, size=9.5, color=MUTED)
    if st:
        p.button(26, y + 52, 84, 22, "בוצע ✓", kind="safe", size=11)
    else:
        p.button(26, y + 52, 84, 22, "לאמץ", size=11)
p.rect(16, 372, 268, 70, r=14, fill=AI_TINT, stroke=AI_TINT)
p.text(272, 394, "✦ טיפ מה-AI", size=12, bold=True, color=AI_INK)
p.text(272, 420, "בשלישי נשארו 2 פתוש: נסי 10 במקום 12.", size=11, color=AI_INK)
p.text(150, 472, "התחזית משתפרת ככל שיש יותר הזמנות.", size=11, color=MUTED, anchor="middle")
save("f6-forecast.svg", [p])

# F7 + F8: shared pieces of the order screens -----------------------------------
def chat_icon(ph, x, y, color=INK):
    X = ph.x + x
    ph.parts.append(f"<path d='M{X} {y} h14 v10 h-9 l-4 4 v-4 h-1 z' fill='none' stroke='{color}' "
                    "stroke-width='1.5' stroke-linejoin='round'/>")


def flag_icon(ph, x, y, color=INK):
    X = ph.x + x
    ph.parts.append(f"<path d='M{X} {y + 14} v-14 h11 l-3 4 l3 4 h-11' fill='none' stroke='{color}' "
                    "stroke-width='1.5' stroke-linejoin='round'/>")


def order_top(ph, done):
    """Top of S-08: order summary, the four steps (first `done` are ticked), chat and report."""
    ph.card(16, 56, 268, 82)
    ph.text(272, 78, "מטבח אום ג'ריס", size=13, bold=True)
    ph.text(272, 98, "מקלובה עם עוף ×2", size=11)
    ph.text(28, 98, "₪110", size=11, anchor="start")
    ph.line(28, 107, 272, 107)
    ph.text(272, 126, 'סה"כ', bold=True)
    ph.text(28, 126, "₪110", bold=True, anchor="start")
    for i, t in enumerate(["נשלחה, ממתינה למטבח", "המטבח אישר", "מוכנה לאיסוף", "נאספה"]):
        y, on = 158 + i * 24, i < done
        ph.parts.append(f"<circle cx='{ph.x + 274}' cy='{y}' r='8' fill='{SAFE if on else '#fff'}' "
                        f"stroke='{SAFE if on else '#C9C9C9'}' stroke-width='1.5'/>")
        if on:
            ph.text(274, y + 4, "✓", size=10, bold=True, color="#fff", anchor="middle")
        ph.text(258, y + 4, t, bold=(i == done - 1), color=INK if on else MUTED)


def order_actions(ph, y, report_dy=58):
    ph.button(16, y, 268, 36, "לכתוב למטבח", size=13)
    chat_icon(ph, 204, y + 12, "#fff")
    ph.text(142, y + report_dy, "דיווח על בעיה", bold=True, anchor="middle")
    flag_icon(ph, 188, y + report_dy - 11)


# F7: Order chat ----------------------------------------------------------------
a = Phone(x=640, title="הזמנה #1042", back=True)
order_top(a, 2)
a.text(284, 262, "תשלום במזומן או ב-Bit באיסוף", size=11, color=SAFE_INK)
a.rect(10, 274, 280, 48, r=24, fill="none", stroke=ACCENT, sw=1.5, dash=True)
order_actions(a, 280, report_dy=116)
a.text(150, 366, "לחיצה על הכפתור ← צ'אט ההזמנה", size=11, color=ACCENT_DEEP, anchor="middle")

b = Phone(x=320, title="מטבח אום ג'ריס", back=True)
b.rect(1, 47, 298, 28, r=0, fill=SAFE_TINT, stroke=SAFE_TINT)
b.text(150, 65, "מספרי הטלפון מוסתרים, השיחה רק בתוך לוקמה", size=10.5, color=SAFE_INK, anchor="middle")
msgs = [(True, ["שלום, אגיע ב-18:30"], "17:42"),
        (False, ["מצוין, האוכל יהיה מוכן.", "לשים את הרוטב בצד?"], "17:44"),
        (True, ["כן, בבקשה"], "17:45"),
        (False, ["בשמחה, נתראה!"], "17:45")]
y = 300
for mine, lines, at in msgs:
    w, h = max(len(t) for t in lines) * 6.4 + 30, 32 + len(lines) * 17
    x = 12 if mine else W - 12 - w  # RTL: my messages are on the left
    b.rect(x, y, w, h, r=16, fill=INK if mine else CHIP, stroke=INK if mine else CHIP)
    for j, t in enumerate(lines):
        b.text(x + w - 14, y + 21 + j * 17, t, color="#fff" if mine else INK)
    b.text(x + 14, y + h - 9, at, size=9, color="#D4D4D4" if mine else MUTED, anchor="start")
    y += h + 7
b.rect(62, 548, 226, 40, r=20)
b.text(274, 572, "כתבו הודעה...", color=MUTED)
b.button(12, 548, 42, 40, "➤")

c = Phone(x=0, title="המטבח שלי · הזמנות")
c.text(284, 74, "בהכנה (2)", bold=True)
for i, (num, who, item, price) in enumerate([("1042", "סאמי", "מקלובה עם עוף ×2", "₪110"),
                                             ("1043", "רנא", "פתוש ×1", "₪32")]):
    y = 84 + i * 126
    c.card(16, y, 268, 116)
    c.text(272, y + 26, f"#{num} · {who}", bold=True)
    c.text(94, y + 26, price, bold=True, anchor="start")
    chat_icon(c, 62, y + 15)
    flag_icon(c, 32, y + 15)
    c.text(272, y + 50, f"• {item}", size=11)
    c.text(272, y + 68, "היום · איסוף מהמטבח", size=10, color=MUTED)
    c.button(112, y + 78, 160, 28, "מוכן ✓")
    c.button(28, y + 78, 78, 28, "ביטול", kind="outline")
c.parts.append(f"<circle cx='{c.x + 69}' cy='106' r='15' fill='none' stroke='{ACCENT}' stroke-width='1.5' stroke-dasharray='5 4'/>")
c.text(150, 352, "סמל הצ'אט ← השיחה של ההזמנה הזו בלבד", size=11, color=ACCENT_DEEP, anchor="middle")
c.text(150, 398, "שיחה חדשה, לפני ההודעה הראשונה:", size=11, color=MUTED, anchor="middle")
c.rect(16, 408, 268, 84, r=14, fill=PANEL, dash=True)
c.text(150, 455, "אין עדיין הודעות. התחילו שיחה", color=MUTED, anchor="middle")
save("f7-order-chat.svg", [a, b, c])

# F8: Review after pickup + problem report ----------------------------------------
a = Phone(x=640, title="הזמנה #1042", back=True)
order_top(a, 4)
order_actions(a, 252)
a.card(16, 326, 268, 190, stroke=ACCENT, sw=1.5)
a.text(150, 352, "איך היה האוכל?", size=14, bold=True, anchor="middle")
for i in range(5):  # RTL: the first star is on the right
    a.text(226 - i * 38, 390, "★" if i < 4 else "☆", size=28, color=ACCENT, anchor="middle")
a.rect(28, 404, 244, 50, r=12)
a.text(260, 424, "טעים מאוד")
a.text(30, 466, "9/500", size=9, color=MUTED, anchor="start")
a.button(28, 472, 244, 34, "שליחת דירוג")
a.button(16, 530, 268, 36, "הזמנה חוזרת", kind="outline")

b = Phone(x=320, title="הזמנה #1042", back=True)
order_top(b, 4)
order_actions(b, 252)
b.card(16, 326, 268, 92)
b.text(272, 350, "הדירוג שלך", size=13, bold=True)
for i in range(5):
    b.text(264 - i * 21, 376, "★" if i < 4 else "☆", size=18, color=ACCENT, anchor="middle")
b.text(272, 402, "טעים מאוד")
b.button(16, 432, 268, 36, "הזמנה חוזרת", kind="outline")
b.rect(16, 542, 268, 42, r=10, fill=INK, stroke=INK)
b.text(270, 568, "תודה על הדירוג!", color="#fff")

c = Phone(x=0, title="הזמנה #1042", back=True)
order_top(c, 4)
c.rect(0, 0, W, H, r=30, fill="rgba(0,0,0,0.45)", stroke="#D4D4D4")
c.rect(1, 200, 298, 399, r=28, stroke="#fff")
c.text(280, 236, "מה הבעיה?", size=17, bold=True)
rows = [[("איכות האוכל", 88, False), ("אלרגיה או רכיב שלא צוין", 160, True)],
        [("מישהו לא הגיע", 100, False), ("איחור", 56, False)],
        [("התנהגות לא הולמת", 124, False), ("ניקיון", 58, False)],
        [("משהו אחר", 78, False)]]
for r, row in enumerate(rows):
    right = 280
    for label, w, on in row:
        c.chip(right - w, 252 + r * 36, w, label, on=on, h=28)
        right -= w + 6
c.rect(20, 404, 260, 84, r=12)
c.text(268, 426, "היו אגוזים במנה ולא כתבו")
c.text(22, 502, "24/1000", size=9, color=MUTED, anchor="start")
c.button(20, 520, 260, 44, "שליחת דיווח", size=14)
save("f8-reviews-reports.svg", [a, b, c])

# F9: Admin panel (overview, kitchens, reports) --------------------------------
def admin_phone(x, active):
    ph = Phone(x=x, title="ניהול", back=True)
    for i, label in enumerate(["סקירה", "מטבחים", "דיווחים", "דוח חודשי"]):
        cx = W - 40 - i * 73
        on = i == active
        ph.text(cx, 68, label, size=12, bold=on, color=INK if on else MUTED, anchor="middle")
        if on:
            ph.rect(cx - 28, 77, 56, 3, r=1.5, fill=ACCENT, stroke=ACCENT)
    ph.line(0, 80, W, 80)
    return ph


a = admin_phone(640, 0)
stats = [("ממתינים לאישור", "1", ACCENT_DEEP), ("מטבחים פעילים", "3", SAFE),
         ("הזמנות היום", "12", INK), ("הזמנות פתוחות", "7", INK),
         ("דיווחים פתוחים", "2", ACCENT_DEEP), ("לקוחות שהזמינו", "46", INK)]
for i, (lab, val, color) in enumerate(stats):
    x, y = 154 - (i % 2) * 138, 96 + (i // 2) * 94
    a.card(x, y, 130, 84)
    a.text(x + 65, y + 42, val, size=24, bold=True, color=color, anchor="middle")
    a.text(x + 65, y + 66, lab, size=11, color=MUTED, anchor="middle")
a.text(150, 404, "מספר כתום = יש משהו שמחכה לטיפול", size=11, color=ACCENT_DEEP, anchor="middle")

b = admin_phone(320, 1)
kitchens = [("מטבח נור · שפרעם", "ממתין", "אוכל ביתי של סבתא", "רחוב 12 · המנות שלי: 3", True, True),
            ("מטבח אום ג'ריס · נצרת", "פעיל", "כל יום משהו אחר", "רחוב 4 · המנות שלי: 6 · ★ 4.8 (37)", False, True),
            ("מטבח אלבלד · יפיע", "מושעה", "מאפים ומתוקים", "רחוב 9 · המנות שלי: 5 · ★ 3.1 (8)", True, False)]
for i, (name, state, bio, info, can_open, can_stop) in enumerate(kitchens):
    y = 94 + i * 136
    b.card(16, y, 268, 126, stroke=ACCENT if i == 0 else LINE, sw=1.5 if i == 0 else 1)
    b.text(272, y + 24, name, bold=True)
    fill, color = [(AI_SOFT, ACCENT_DEEP), (SAFE_TINT, SAFE_INK), (WARN_TINT, WARN_INK)][i]
    b.rect(24, y + 10, 54, 22, r=11, fill=fill, stroke=fill)
    b.text(51, y + 25, state, size=11, weight="600", color=color, anchor="middle")
    b.text(272, y + 46, bio, size=11)
    b.text(272, y + 66, "כתובת (פרטי): " + info, size=9.5, color=MUTED)
    if can_open:
        b.button(162, y + 82, 110, 30, "אישור" if i == 0 else "הפעלה מחדש")
    if can_stop:
        b.button(44 if can_open else 162, y + 82, 110, 30, "השעיה", kind="outline")

c = admin_phone(0, 2)
c.text(284, 108, "להציג גם שטופלו")
c.rect(16, 94, 38, 20, r=10, fill=INK, stroke=INK)
c.rect(18, 96, 16, 16, r=8, fill="#fff", stroke="#fff")
reports = [("אלרגיה או רכיב שלא צוין", "מטבח אלבלד", "1051", "היו אגוזים ולא כתבו", False),
           ("איחור", "מטבח אום ג'ריס", "1047", "חיכיתי חצי שעה", False),
           ("איכות האוכל", "מטבח אום ג'ריס", "1032", "✓ דיברנו עם המטבח", True)]
for i, (why, kit, num, body, done) in enumerate(reports):
    y = 128 + i * 118
    c.card(16, y, 268, 108, stroke=WARN_LINE if i == 0 else LINE)
    c.text(272, y + 24, ("⚠ " if i == 0 else "") + why, bold=True, color=WARN_INK if i == 0 else INK)
    c.text(272, y + 44, kit, size=11)
    c.text(272, y + 64, f"הזמנה #{num}", size=11, color=MUTED)
    c.text(272, y + 86, body, size=11, color=SAFE if done else INK)
    if done:
        c.text(56, y + 60, "טופל", size=12, bold=True, color=SAFE, anchor="middle")
    else:
        c.button(24, y + 40, 64, 30, "טופל", kind="outline")
save("f9-admin.svg", [a, b, c])

# F9: Monthly statement (wide web screen) --------------------------------------
TW, TH = 700, 330
p = Phone.__new__(Phone)
p.x, p.parts = 0, []
p.rect(0, 0, TW, TH, r=16, stroke="#D4D4D4", sw=1.5)
p.text(TW - 20, 32, "ניהול · דוח חודשי", size=16, bold=True)
p.line(0, 46, TW, 46)
p.field(530, 60, 150, 40, "חודש", "דצמבר 2026")
p.field(400, 60, 120, 40, "שיעור עמלה %", "10")
p.button(350, 64, 40, 32, "↻", kind="outline")
cols = [680, 440, 340, 245, 155, 85]
for x, t in zip(cols, ["מטבחים", "הזמנות שהושלמו", "מכירות", "עמלה", "נדחו", "לא הגיעו"]):
    p.text(x, 134, t, size=11, bold=True, color=MUTED)
p.line(20, 146, TW - 20, 146)
rows = [("מטבח אום ג'ריס · נצרת", "24", "₪1680", "₪168", "1", "2"),
        ("בית הסת' האלה · נצרת", "15", "₪930", "₪93", "0", "1"),
        ("חלוויאת סמא · יפיע", "9", "₪410", "₪41", "2", "0"),
        ("סה\"כ", "48", "₪3020", "₪302", "", "")]
for i, row in enumerate(rows):
    y = 172 + i * 40
    for x, t in zip(cols, row):
        p.text(x, y, t, size=13, bold=(i == 3))
    if i < 3:
        p.line(20, y + 14, TW - 20, y + 14)
(OUT / "f9-statement.svg").write_text(
    f"<svg xmlns='http://www.w3.org/2000/svg' width='{TW + 10}' height='{TH + 10}' viewBox='-5 -5 {TW + 10} {TH + 10}'>"
    + defs("f9-statement") + p.svg() + "</svg>", encoding="utf-8")

# F9: Kitchen states diagram ----------------------------------------------------
parts = []
uid = "f9-kitchen-states"
node(520, 40, "ממתין", "start")
node(290, 40, "פעיל", "done")
node(290, 180, "מושעה", "stop")
arrow(518, 60, 412, 60, "הנהלה: אישור", uid=uid)
arrow(330, 80, 330, 178, "הנהלה: השעיה", 280, 134, uid=uid)
arrow(370, 180, 370, 82, "הנהלה: הפעלה מחדש", 436, 134, uid=uid)
arrow(580, 80, 412, 200, "הנהלה: השעיה", 552, 160, uid=uid)
parts.append(f"<text x='410' y='262' font-size='11' fill='{MUTED}' text-anchor='middle' direction='rtl' {FONT}>"
             "רק מטבח \"פעיל\" מופיע ללקוחות ומקבל הזמנות חדשות.</text>")
(OUT / f"{uid}.svg").write_text(
    "<svg xmlns='http://www.w3.org/2000/svg' width='520' height='280' viewBox='0 0 520 280'>"
    + defs(uid) + "<g transform='translate(-160,0)'>" + "".join(parts) + "</g></svg>", encoding="utf-8")

print("wireframes written to", OUT)

"""Draws the grey wireframes for the feature PRDs (docs/prd/F*.md).

Run: python docs/prd/wireframes/make_wireframes.py
Each phone is 300x600. Text is Hebrew, right-aligned (RTL).
"""
from pathlib import Path
from xml.sax.saxutils import escape

OUT = Path(__file__).parent
W, H = 300, 600
INK, MID, LIGHT, LINE = "#222", "#777", "#eee", "#999"
FONT = "font-family='Arial, sans-serif'"


class Phone:
    def __init__(self, x=0, title=""):
        self.x, self.parts = x, []
        self.rect(0, 0, W, H, r=28, fill="#fff", stroke=INK, sw=2)
        self.rect(0, 0, W, 44, r=0, fill=LIGHT, stroke="none")
        self.text(W - 16, 28, title, size=15, bold=True)

    def rect(self, x, y, w, h, r=8, fill="#fff", stroke=LINE, sw=1, dash=False):
        d = " stroke-dasharray='5 4'" if dash else ""
        self.parts.append(
            f"<rect x='{self.x + x}' y='{y}' width='{w}' height='{h}' rx='{r}' "
            f"fill='{fill}' stroke='{stroke}' stroke-width='{sw}'{d}/>"
        )

    def text(self, x, y, s, size=12, bold=False, color=INK, anchor="end"):
        b = " font-weight='bold'" if bold else ""
        # With direction='rtl', SVG reads start/end from the right: flip them so
        # "end" keeps meaning "the text ends at x" (right-aligned Hebrew).
        anchor = {"end": "start", "start": "end"}.get(anchor, anchor)
        self.parts.append(
            f"<text x='{self.x + x}' y='{y}' font-size='{size}' fill='{color}' "
            f"text-anchor='{anchor}' direction='rtl' {FONT}{b}>{escape(s)}</text>"
        )

    def button(self, x, y, w, h, label, filled=True):
        self.rect(x, y, w, h, r=h / 2, fill=MID if filled else "#fff", stroke=INK if not filled else MID)
        self.text(x + w / 2, y + h / 2 + 4, label, size=12, bold=True,
                  color="#fff" if filled else INK, anchor="middle")

    def image(self, x, y, w, h):
        self.rect(x, y, w, h, r=6, fill=LIGHT)
        self.parts.append(
            f"<path d='M{self.x + x} {y} L{self.x + x + w} {y + h} M{self.x + x + w} {y} L{self.x + x} {y + h}' "
            f"stroke='#ccc'/>"
        )

    def svg(self):
        return "".join(self.parts)


def save(name, phones, width=None, caption=""):
    width = width or max(p.x for p in phones) + W + 10
    h = H + (30 if caption else 10)
    body = "".join(p.svg() for p in phones)
    cap = (f"<text x='{width / 2}' y='{H + 22}' font-size='12' fill='{MID}' text-anchor='middle' "
           f"direction='rtl' {FONT}>{escape(caption)}</text>") if caption else ""
    (OUT / name).write_text(
        f"<svg xmlns='http://www.w3.org/2000/svg' width='{width}' height='{h}' viewBox='-5 -5 {width + 5} {h + 5}'>"
        f"{body}{cap}</svg>", encoding="utf-8")


# F1: Ask AI ------------------------------------------------------------------
p = Phone(title="שאל AI")
p.text(284, 66, "כל תשובה נבדקת מול: גלוטן.", color=MID)
p.rect(110, 80, 174, 36, r=14, fill=MID, stroke="none")
p.text(274, 103, "משהו קליל עד 40 שקל", color="#fff")
p.rect(16, 126, 268, 70, r=12, fill=LIGHT)
p.text(272, 146, "הבנתי שמחפשים:", bold=True)
for i, t in enumerate(["עד 40 ₪", "קליל", "בלי גלוטן"]):
    p.rect(196 - i * 80, 158, 72, 24, r=12)
    p.text(232 - i * 80, 175, t, anchor="middle")
p.rect(16, 204, 268, 26, r=6, dash=True)
p.text(272, 222, "הסתרתי 2 מנות עם גלוטן", size=11, color=MID)
p.text(284, 250, "מצאתי 3 מנות", bold=True)
for i in range(3):
    y = 260 + i * 78
    p.rect(16, y, 268, 58)
    p.image(24, y + 6, 46, 46)
    p.text(272, y + 22, f"שם מנה {i + 1}", bold=True)
    p.text(272, y + 42, "מטבח · ₪35 · נשארו 4", size=11, color=MID)
    p.text(272, y + 72, "✓ 35 ₪ בתקציב · קליל", size=10, color=MID)
for i, t in enumerate(["קליל ובריא", "ביתי ומשביע", "מתוק בלי אגוזים"]):
    p.button(196 - i * 90, 500, 84, 28, t, filled=False)
p.rect(70, 540, 214, 44, r=22)
p.text(270, 567, "כתבו כמו שמדברים עם חבר", color=MID)
p.button(16, 540, 46, 44, "➤")
save("f1-ai-search.svg", [p])

# F2: Cart --------------------------------------------------------------------
p = Phone(title="הסל שלך")
p.text(284, 68, "ממטבח אם ג'ריס · מחר", color=MID)
p.rect(16, 80, 268, 44, r=8, dash=True)
p.text(272, 107, "מנה X: יש בו שומשום", size=11, bold=True)
p.button(24, 92, 90, 22, "להסיר מהסל", filled=False)
for i in range(2):
    y = 134 + i * 60
    p.rect(16, y, 268, 50)
    p.text(272, y + 20, f"מנה {i + 1}", bold=True)
    p.text(272, y + 38, "₪55", size=11, color=MID)
    p.button(24, y + 13, 24, 24, "+", filled=False)
    p.text(64, y + 30, "1", anchor="middle")
    p.button(80, y + 13, 24, 24, "−", filled=False)
p.text(284, 274, "איך לקבל?", bold=True)
p.button(150, 284, 134, 32, "איסוף מהמטבח")
p.button(16, 284, 128, 32, "משלוח (+15 ₪)", filled=False)
p.rect(16, 326, 268, 38)
p.text(272, 350, "כתובת למשלוח", color=MID)
p.rect(16, 372, 268, 38)
p.text(272, 396, "הערה למטבח (לא חובה)", color=MID)
for i, (a, b) in enumerate([("אוכל", "₪110"), ("משלוח", "₪0"), ('סה"כ', "₪110")]):
    p.text(272, 436 + i * 22, a, bold=(i == 2))
    p.text(28, 436 + i * 22, b, bold=(i == 2), anchor="start")
p.text(284, 516, "תשלום במזומן או ב-Bit באיסוף", size=11, color=MID)
p.button(16, 536, 268, 48, "הזמנה · ₪110")
save("f2-cart.svg", [p])

# F3: Nearby kitchens + kitchen page -------------------------------------------
a = Phone(x=320, title="בית")
a.text(284, 70, "מטבחים קרובים אליך", size=14, bold=True)
a.button(16, 56, 90, 24, "נצרת ▾", filled=False)
for i in range(3):
    y = 92 + i * 66
    a.rect(16, y, 268, 56)
    a.image(228, y + 6, 46, 44)
    a.text(218, y + 22, f"מטבח {i + 1}", bold=True)
    a.text(218, y + 42, f"★4.8 · {1.2 + i:.1f} ק״מ · 3 מנות", size=11, color=MID)
a.text(150, 320, "מצב ריק:", size=11, color=MID, anchor="middle")
a.rect(16, 330, 268, 70, r=10, dash=True)
a.text(272, 354, "אין מטבחים פתוחים כרגע ברדיוס 10 ק״מ.", size=11)
a.button(150, 366, 124, 26, "הרחבה ל־25 ק״מ", filled=False)
a.text(150, 440, "לחיצה על מטבח ← דף מטבח", size=11, color=MID, anchor="middle")
b = Phone(x=0, title="דף מטבח")
b.image(16, 56, 268, 90)
b.text(284, 170, "מטבח אם ג'ריס", size=16, bold=True)
b.text(284, 190, "★4.8 (37) · 1.2 ק״מ", color=MID)
b.text(284, 212, "אוכל ביתי מהמטבח של סבתא...", size=11, color=MID)
b.text(284, 240, "תפריט", bold=True)
for i in range(2):
    y = 250 + i * 64
    b.rect(16, y, 268, 54)
    b.image(24, y + 6, 42, 42)
    b.text(272, y + 22, f"מנה {i + 1}", bold=True)
    b.text(272, y + 42, "₪45 · נשארו 6", size=11, color=MID)
b.text(284, 400, "ביקורות", bold=True)
for i in range(2):
    y = 410 + i * 56
    b.rect(16, y, 268, 46)
    b.text(272, y + 20, "★★★★★", size=11)
    b.text(272, y + 38, "טעים מאוד!", size=11, color=MID)
b.button(16, 540, 268, 44, "לסל · 2 מנות · ₪90")
save("f3-kitchens.svg", [b, a])

# F4: Dish editor -------------------------------------------------------------
p = Phone(title="מנה חדשה")
p.image(16, 54, 268, 70)
p.text(150, 140, "מנות עם תמונה אמיתית מוזמנות יותר", size=10, color=MID, anchor="middle")
for i, t in enumerate(["שם המנה", "רכיבים"]):
    p.rect(16, 150 + i * 44, 268, 36)
    p.text(272, 173 + i * 44, t, color=MID)
p.button(16, 240, 268, 32, "✦ תכתוב לי תיאור ותציע מחיר")
p.rect(16, 280, 268, 48, r=8, dash=True)
p.text(272, 298, "מחיר מוצע: ₪45–₪60", size=11, bold=True)
p.text(272, 316, "מנות דומות באזור נמכרות בערך ב-₪50", size=10, color=MID)
p.rect(16, 336, 268, 46)
p.text(272, 356, "תיאור", color=MID)
p.rect(184, 390, 100, 32)
p.text(272, 411, "מחיר ₪", color=MID)
p.text(284, 444, "קטגוריות", bold=True)
for i, t in enumerate(["עוף", "ביתי", "משביע"]):
    p.button(226 - i * 64, 452, 58, 22, t, filled=(i < 2))
p.rect(16, 482, 268, 74, r=8, stroke=INK, sw=2)
p.text(272, 500, "אלרגנים", bold=True)
for i, t in enumerate(["גלוטן", "אגוזים", "חלב", "ביצים"]):
    p.button(222 - i * 64, 508, 56, 20, t, filled=(i < 2))
p.rect(256, 536, 14, 14, r=2)
p.text(248, 548, "אני מאשרת שרשימת האלרגנים נכונה ומלאה", size=10, bold=True)
p.button(16, 562, 268, 30, "שמירה")
save("f4-dish-editor.svg", [p])

# F5: Order states diagram ----------------------------------------------------
parts = []


def node(x, y, label, final=False):
    sw = 3 if final else 1.5
    parts.append(f"<rect x='{x}' y='{y}' width='120' height='40' rx='20' fill='{LIGHT if final else '#fff'}' "
                 f"stroke='{INK}' stroke-width='{sw}'/>")
    parts.append(f"<text x='{x + 60}' y='{y + 25}' font-size='13' text-anchor='middle' direction='rtl' "
                 f"{FONT} font-weight='bold'>{escape(label)}</text>")


def arrow(x1, y1, x2, y2, label="", lx=None, ly=None):
    parts.append(f"<line x1='{x1}' y1='{y1}' x2='{x2}' y2='{y2}' stroke='{INK}' stroke-width='1.5' "
                 f"marker-end='url(#a)'/>")
    if label:
        parts.append(f"<text x='{lx if lx is not None else (x1 + x2) / 2}' y='{ly if ly is not None else (y1 + y2) / 2 - 6}' "
                     f"font-size='11' fill='{MID}' text-anchor='middle' direction='rtl' {FONT}>{escape(label)}</text>")


node(500, 30, "נשלחה")
node(500, 150, "אושרה")
node(500, 270, "מוכנה לאיסוף")
node(500, 390, "נאספה", final=True)
node(240, 30, "נדחתה", final=True)
node(240, 270, "בוטלה", final=True)
arrow(560, 70, 560, 148, "טבחית: אישור", 610, 112)
arrow(560, 190, 560, 268, "טבחית: מוכן ✓", 612, 232)
arrow(560, 310, 560, 388, "טבחית: הלקוח אסף", 620, 352)
arrow(498, 50, 362, 50, "טבחית: דחייה")
arrow(498, 290, 362, 290, "טבחית: הלקוח לא הגיע", 430, 282)
arrow(510, 180, 340, 270, "טבחית: ביטול", 420, 214)
arrow(520, 70, 330, 268, "לקוח: ביטול", 395, 150)
parts.append(f"<text x='300' y='470' font-size='11' fill='{MID}' text-anchor='middle' direction='rtl' {FONT}>"
             "מסגרת עבה = מצב סיום. מנות חוזרות לתפריט רק בדחייה או בביטול לפני \"מוכנה\".</text>")
(OUT / "f5-order-states.svg").write_text(
    "<svg xmlns='http://www.w3.org/2000/svg' width='700' height='490' viewBox='0 0 700 490'>"
    "<defs><marker id='a' markerWidth='10' markerHeight='8' refX='9' refY='4' orient='auto'>"
    f"<path d='M0,0 L10,4 L0,8 z' fill='{INK}'/></marker></defs>"
    "<g transform='translate(-60,0)'>" + "".join(parts) + "</g></svg>",
    encoding="utf-8")

# F5: Kitchen orders list -----------------------------------------------------
p = Phone(title="המטבח שלי · הזמנות")
for i, (lab, val) in enumerate([("הזמנות היום", "5"), ("הכנסה צפויה", "₪420")]):
    x = 152 - i * 136
    p.rect(x, 56, 132, 56, r=10, fill=LIGHT)
    p.text(x + 120, 78, lab, size=11, color=MID)
    p.text(x + 120, 102, val, size=18, bold=True)
p.text(284, 138, "הזמנות חדשות (1)", bold=True)
p.rect(16, 148, 268, 112, r=10, stroke=INK, sw=2)
p.text(272, 170, "#1042 · סאמי · מחר", bold=True)
p.text(272, 190, "2× מקלובה, 1× פתוש", size=11, color=MID)
p.text(272, 208, "איסוף מהמטבח · ₪135", size=11, color=MID)
p.button(152, 220, 120, 30, "אישור")
p.button(26, 220, 120, 30, "דחייה", filled=False)
p.text(284, 286, "בהכנה (2)", bold=True)
for i in range(2):
    y = 296 + i * 96
    p.rect(16, y, 268, 86)
    p.text(272, y + 22, f"#10{38 + i} · לקוח · היום", bold=True)
    p.text(272, y + 42, "1× קובה", size=11, color=MID)
    p.button(152, y + 50, 120, 28, "מוכן ✓")
    p.button(26, y + 50, 120, 28, "לכתוב ללקוח", filled=False)
p.text(284, 500, "הסתיימו (4) ▾", bold=True, color=MID)
save("f5-kitchen-orders.svg", [p])

# F6: Forecast ----------------------------------------------------------------
p = Phone(title="המטבח שלי · תחזית")
p.rect(16, 56, 268, 330, r=12, fill=LIGHT)
p.text(272, 82, "מה להכין ליום שלישי?", size=14, bold=True)
rows = [("מקלובה: להכין 7 מנות", "באותו יום בשבועות הקודמים מכרת בממוצע 6", None),
        ("פתוש: להכין 11 מנות", "באותו יום מכרת בממוצע 9.5 · נשארות בממוצע 2", None),
        ("קובה: להכין 3 מנות", "בממוצע את מוכרת 2.4 ביום · הערכה ראשונית", "done")]
for i, (t, s, st) in enumerate(rows):
    y = 100 + i * 90
    p.rect(26, y, 248, 78)
    p.text(262, y + 24, t, bold=True)
    p.text(262, y + 44, s, size=9, color=MID)
    if st:
        p.text(80, y + 68, "בוצע ✓", size=12, bold=True, anchor="middle")
    else:
        p.button(36, y + 52, 84, 22, "לאמץ", filled=False)
p.rect(16, 398, 268, 70, r=12, fill=LIGHT)
p.text(272, 420, "💡", size=13)
p.text(272, 444, "בשלישי נשארו 2 פתוש: נסי 10 במקום 12.", size=11)
p.text(150, 500, "התחזית משתפרת ככל שיש יותר הזמנות.", size=11, color=MID, anchor="middle")
save("f6-forecast.svg", [p])

print("wireframes written to", OUT)

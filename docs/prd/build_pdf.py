"""Builds the Moodle submission (Sprint 01) from the feature PRDs.

    python docs/prd/build_pdf.py

Writes docs/prd/out/sprint01.html and, with Chrome or Edge installed,
docs/prd/out/sprint01.pdf. Team names and the GitHub link come from team.json.
No third-party packages: a small Markdown reader that covers what the PRDs use
(headings, tables, lists, bold, inline code, images, paragraphs).
"""
import html
import json
import re
import shutil
import subprocess
from pathlib import Path

HERE = Path(__file__).parent
OUT = HERE / "out"
FEATURES = sorted(HERE.glob("F*.md"))
team = json.loads((HERE / "team.json").read_text(encoding="utf-8"))
# Optional and git-ignored: student ID numbers, {"ids": {"<name>": "<id>"}}
LOCAL = HERE / "team.local.json"
ids = json.loads(LOCAL.read_text(encoding="utf-8"))["ids"] if LOCAL.exists() else {}
FONTS = HERE.parents[1] / "app" / "assets" / "fonts"
CREDITS = HERE.parents[1] / "scripts" / "demo-photos" / "credits.json"


def fill(text: str) -> str:
    return text.replace("{{STUDENT_A}}", team["student_a"]).replace("{{STUDENT_B}}", team["student_b"])


def inline(s: str) -> str:
    s = html.escape(s, quote=False)
    s = re.sub(r"`([^`]+)`", r"<code>\1</code>", s)
    s = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", s)
    return s


def image(alt: str, src: str) -> str:
    path = HERE / src
    if path.suffix == ".svg" and path.exists():
        svg = path.read_text(encoding="utf-8")
        return f'<figure class="wf">{svg}<figcaption>{html.escape(alt)}</figcaption></figure>'
    return f'<img alt="{html.escape(alt)}" src="{html.escape(src)}">'


def md_to_html(md: str) -> str:
    out, para, table, items = [], [], [], []

    def flush():
        if para:
            out.append(f"<p>{inline(' '.join(para))}</p>")
            para.clear()
        if items:
            out.append("<ul>" + "".join(f"<li>{inline(i)}</li>" for i in items) + "</ul>")
            items.clear()
        if table:
            rows = [r for r in table if not re.fullmatch(r"\|[\s\-|:]+\|", r)]
            cells = [[c.strip() for c in r.strip().strip("|").split("|")] for r in rows]
            head, body = cells[0], cells[1:]
            empty_head = all(not c for c in head)
            h = "" if empty_head else "<thead><tr>" + "".join(f"<th>{inline(c)}</th>" for c in head) + "</tr></thead>"
            b = "".join("<tr>" + "".join(f"<td>{inline(c)}</td>" for c in r) + "</tr>" for r in body)
            out.append(f'<table class="{"meta" if empty_head else ""}">{h}<tbody>{b}</tbody></table>')
            table.clear()

    for line in md.splitlines():
        s = line.rstrip()
        if s.startswith("<div") or s.startswith("</div"):
            flush()
            continue
        if not s.strip():
            flush()
            continue
        m = re.match(r"^(#{1,3})\s+(.*)", s)
        if m:
            flush()
            n = len(m.group(1))
            out.append(f"<h{n}>{inline(m.group(2))}</h{n}>")
            continue
        m = re.match(r"^!\[(.*?)\]\((.*?)\)", s)
        if m:
            flush()
            out.append(image(m.group(1), m.group(2)))
            continue
        if s.startswith("|"):
            if (para or items) and not table:
                flush()
            table.append(s)
            continue
        if re.match(r"^\s*-\s+", s):
            if para:
                flush()
            items.append(re.sub(r"^\s*-\s+", "", s))
            continue
        if table:
            flush()
        para.append(s.strip())
    flush()
    return "\n".join(out)


CSS = """
@page { size: A4; margin: 16mm 14mm; }
body { direction: rtl; font-family: Arial, 'Segoe UI', sans-serif; font-size: 10.5pt; color: #1b1b1b; line-height: 1.5; }
h1 { font-size: 18pt; margin: 0 0 10px; border-bottom: 3px solid #333; padding-bottom: 6px; }
h2 { font-size: 13pt; margin: 18px 0 6px; color: #222; }
h3 { font-size: 11pt; }
table { border-collapse: collapse; width: 100%; margin: 6px 0 10px; page-break-inside: auto; }
tr { page-break-inside: avoid; }
th, td { border: 1px solid #bbb; padding: 4px 6px; text-align: right; vertical-align: top; }
th { background: #eee; }
table.meta td:first-child { width: 28%; background: #f6f6f6; }
code { direction: ltr; unicode-bidi: embed; font-family: Consolas, monospace; font-size: 9pt; background: #f2f2f2; padding: 0 3px; }
ul { margin: 4px 0 8px; padding-right: 20px; }
li { margin: 2px 0; }
figure.wf { text-align: center; margin: 10px 0; page-break-inside: avoid; }
figure.wf svg { max-width: 100%; height: auto; max-height: 150mm; }
figcaption { font-size: 9pt; color: #555; }
.credits { page-break-before: always; font-size: 9pt; }
.feature { page-break-before: always; }
.cover { text-align: center; padding-top: 4mm; }
.cover h1 { border: none; font-size: 24pt; margin-bottom: 4px; }
.cover .sub { font-size: 13pt; color: #444; }
.cover + .box { font-size: 9.5pt; padding: 4px 12px; margin: 8px 0; }
.cover + .box td, .cover + .box th { padding: 2px 6px; }
.cover + .box h2 { margin: 10px 0 4px; }
.cover + .box code { font-size: 8pt; }
.box { border: 1px solid #bbb; border-radius: 8px; padding: 10px 14px; margin: 14px 0; text-align: right; }
"""


def cover() -> str:
    rows = "".join(
        f"<tr><td>{html.escape(r['id'])}</td><td>{html.escape(r['name'])}</td><td>{html.escape(r['owner'])}</td>"
        f"<td>{html.escape(r['area'])}</td><td><code>{html.escape(r['doc'])}</code></td></tr>"
        for r in team["features"]
    )
    members = "".join(
        f"<tr><td>{html.escape(m['name'])}</td><td>{html.escape(ids.get(m['name'], ''))}</td><td>{html.escape(m['role'])}</td></tr>" for m in team["members"]
    )
    return f"""
<section class="cover">
  <h1>לוקמה (Lokma)</h1>
  <div class="sub">שוק אוכל ביתי בנצרת והסביבה</div>
  <div class="sub">מטלת התקדמות בפרויקט 01: אפיון ומימוש פיצ'רים (PRD &amp; Flutter)</div>
  <div class="sub">פיתוח אפליקציות מובייל חכמות עם AI · מכללת כנרת · {html.escape(team['date'])}</div>
</section>
<section class="box">
  <h2>1. שם הפרויקט וחברי הצוות</h2>
  <table><thead><tr><th>חבר/ת צוות</th><th>ת"ז</th><th>תחום אחריות</th></tr></thead><tbody>{members}</tbody></table>
  <h2>2. קישור למאגר GitHub (ציבורי)</h2>
  <p><code>{html.escape(team['github'])}</code></p>
  <p>הוראות הרצה: בקובץ README.md בשורש המאגר.</p>
  <h2>3. חלוקת הפיצ'רים ותחומי האחריות</h2>
  <table><thead><tr><th>#</th><th>פיצ'ר</th><th>אחראי/ת</th><th>תחום</th><th>מסמך PRD</th></tr></thead><tbody>{rows}</tbody></table>
  <p>כל פיצ'ר מתועד במסמך PRD נפרד בעמודים הבאים, במבנה של PRD לפיצ'ר מתרגול 1, בתוספת חלקים מתבנית המטלה
  (דרישות לא פונקציונליות, התנהגות AI, Wireframes, מדדי הצלחה). מזהי הדרישות (FR) והסיפורים (US) ייחודיים בכל המסמכים:
  פיצ'ר N משתמש במזהים N01 ומעלה.</p>
</section>
"""


def fonts() -> str:
    """The app's font (IBM Plex) for the wireframes, from app/assets/fonts."""
    out = []
    for script in ("Hebrew", "Arabic"):
        for weight, name in ((400, "Regular"), (500, "Medium"), (600, "SemiBold"), (700, "Bold")):
            f = FONTS / f"IBMPlexSans{script}-{name}.ttf"
            if f.exists():
                out.append(f"@font-face {{ font-family: 'IBM Plex Sans {script}'; font-weight: {weight}; "
                           f"src: url('{f.resolve().as_uri()}'); }}")
    return "\n".join(out)


def photo_credits() -> str:
    """Wireframe photos are from Wikimedia Commons: their licences ask for credit."""
    if not CREDITS.exists():
        return ""
    items = "".join(
        f"<li>{html.escape(c['title'].removeprefix('File:'))}: {html.escape(c['artist'])}, {html.escape(c['license'])}</li>"
        for c in json.loads(CREDITS.read_text(encoding="utf-8")).values()
    )
    return (f'<section class="box credits"><h2>קרדיט לתמונות ב-Wireframes</h2>'
            f"<p>תמונות המנות לקוחות מ-Wikimedia Commons ומשמשות לפי הרישיון של כל תמונה:</p><ul>{items}</ul></section>")


def main():
    OUT.mkdir(exist_ok=True)
    parts = [cover()]
    for f in FEATURES:
        parts.append(f'<section class="feature">{md_to_html(fill(f.read_text(encoding="utf-8")))}</section>')
    parts.append(photo_credits())
    doc = f"<!DOCTYPE html><html lang='he' dir='rtl'><head><meta charset='utf-8'><title>Lokma Sprint 01 PRDs</title><style>{fonts()}{CSS}</style></head><body>{''.join(parts)}</body></html>"
    html_path = OUT / "sprint01.html"
    html_path.write_text(doc, encoding="utf-8")
    print("wrote", html_path)

    browsers = [
        r"C:\Program Files\Google\Chrome\Application\chrome.exe",
        r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
        shutil.which("chrome") or "", shutil.which("google-chrome") or "", shutil.which("msedge") or "",
    ]
    exe = next((b for b in browsers if b and Path(b).exists()), None)
    if not exe:
        print("no Chrome/Edge found: open the HTML and print it to PDF")
        return
    pdf = OUT / "sprint01.pdf"
    subprocess.run([exe, "--headless=new", "--disable-gpu", "--no-pdf-header-footer",
                    f"--print-to-pdf={pdf}", html_path.resolve().as_uri()], check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=120)
    print("wrote", pdf)


if __name__ == "__main__":
    main()

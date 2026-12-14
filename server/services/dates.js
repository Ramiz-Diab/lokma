// Days are plain "YYYY-MM-DD" strings in Israel time, as the cooks and customers see them.
const DAY = /^\d{4}-\d{2}-\d{2}$/;

export function ilDay(offsetDays = 0, now = Date.now()) {
  const d = new Date(now + offsetDays * 86400000);
  return new Intl.DateTimeFormat("en-CA", { timeZone: "Asia/Jerusalem" }).format(d);
}

export const ilToday = () => ilDay(0);

export function isDay(s) {
  if (typeof s !== "string" || !DAY.test(s)) return false;
  const d = new Date(`${s}T00:00:00Z`);
  return !Number.isNaN(d.getTime()) && d.toISOString().slice(0, 10) === s;
}

/** Days between two "YYYY-MM-DD" strings (b - a). */
export function dayDiff(a, b) {
  return Math.round((Date.parse(`${b}T00:00:00Z`) - Date.parse(`${a}T00:00:00Z`)) / 86400000);
}

/** A day an order or a portion count may be set for: today up to 7 days ahead. */
export function inOrderWindow(day) {
  if (!isDay(day)) return false;
  const d = dayDiff(ilToday(), day);
  return d >= 0 && d <= 7;
}

/** ISO weekday of a day: 1 = Monday .. 7 = Sunday. */
export function isoWeekday(day) {
  const wd = new Date(`${day}T00:00:00Z`).getUTCDay();
  return wd === 0 ? 7 : wd;
}

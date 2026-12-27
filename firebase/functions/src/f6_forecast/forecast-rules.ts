export interface StatRow {
  dish_id: string;
  dish_name: string;
  weekday: number; // ISO: 1 = Monday .. 7 = Sunday
  days_cooked: number;
  portions_sold: number;
  portions_made: number;
}

export interface ForecastRow {
  dish_id: string;
  dish_name: string;
  suggested: number;
  basis: "weekday" | "overall";
  avg_sold: number;
  avg_leftover: number;
  confidence: "low" | "medium" | "high";
}

/** Portions to cook for [weekday]: average sold on that weekday (or overall), +10% buffer. */
export function forecast(stats: StatRow[], weekday: number): ForecastRow[] {
  const byDish = new Map<string, StatRow[]>();
  for (const r of stats) byDish.set(r.dish_id, [...(byDish.get(r.dish_id) ?? []), r]);
  const out: ForecastRow[] = [];
  for (const [dishId, rows] of byDish) {
    const same = rows.find((r) => r.weekday === weekday && r.days_cooked > 0);
    const totalDays = rows.reduce((s, r) => s + r.days_cooked, 0);
    const src = same
      ? { days: same.days_cooked, sold: same.portions_sold, made: same.portions_made, basis: "weekday" as const }
      : {
        days: totalDays,
        sold: rows.reduce((s, r) => s + r.portions_sold, 0),
        made: rows.reduce((s, r) => s + r.portions_made, 0),
        basis: "overall" as const,
      };
    if (src.days === 0) continue;
    const avgSold = src.sold / src.days;
    const avgLeft = (src.made - src.sold) / src.days;
    out.push({
      dish_id: dishId,
      dish_name: rows[0].dish_name,
      suggested: Math.max(1, Math.ceil(avgSold * 1.1)),
      basis: src.basis,
      avg_sold: Math.round(avgSold * 10) / 10,
      avg_leftover: Math.round(avgLeft * 10) / 10,
      confidence: totalDays >= 8 ? "high" : totalDays >= 3 ? "medium" : "low",
    });
  }
  return out.sort((a, b) => b.suggested - a.suggested);
}

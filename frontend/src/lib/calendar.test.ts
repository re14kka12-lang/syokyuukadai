import { describe, expect, it } from "vitest";
import { calendarCells, dailyTotals } from "./calendar";

describe("カレンダー", () => {
  it("曜日の位置に日付を並べる", () => {
    const cells = calendarCells("2026-12");
    // 2026年12月1日は火曜日
    expect(cells.slice(0, 3)).toEqual([null, null, "2026-12-01"]);
    expect(cells.filter(Boolean)).toHaveLength(31);
    expect(cells.length % 7).toBe(0);
  });

  it("うるう年の2月は29日まで", () => {
    expect(calendarCells("2028-02").filter(Boolean)).toHaveLength(29);
  });

  it("日ごとに収入と支出を分けて合計する", () => {
    const totals = dailyTotals([
      { date: "2026-12-25", type: "expense", amount: 800 },
      { date: "2026-12-25", type: "expense", amount: 200 },
      { date: "2026-12-25", type: "income", amount: 5000 },
    ]);
    expect(totals.get("2026-12-25")).toEqual({ income: 5000, expense: 1000 });
  });
});

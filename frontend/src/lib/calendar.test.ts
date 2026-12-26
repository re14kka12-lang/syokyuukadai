import { describe, expect, it } from "vitest";
import { calendarCells, dailyEntries } from "./calendar";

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

  it("日ごとにカテゴリ単位で合計し、支出を金額の大きい順に先に並べる", () => {
    const item = (categoryId: number, type: "income" | "expense", amount: number) => ({
      date: "2026-12-25",
      type,
      amount,
      categoryId,
      categoryName: `c${categoryId}`,
      categoryColor: "#495057",
    });
    const entries = dailyEntries([
      item(1, "expense", 800),
      item(2, "income", 5000),
      item(3, "expense", 900),
      item(1, "expense", 200),
    ]);
    expect(entries.get("2026-12-25")?.map((e) => [e.categoryId, e.amount])).toEqual([
      [1, 1000],
      [3, 900],
      [2, 5000],
    ]);
  });
});

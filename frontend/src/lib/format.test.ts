import { describe, expect, it } from "vitest";
import { groupByDate, shiftMonth, signedYen, formatYen } from "./format";

describe("表示の整形", () => {
  it("年をまたいで月を切り替える", () => {
    expect(shiftMonth("2026-12", 1)).toBe("2027-01");
    expect(shiftMonth("2026-01", -1)).toBe("2025-12");
  });

  it("金額に区切りと記号を付ける", () => {
    expect(signedYen("income", 250000)).toBe("＋250,000円");
    expect(signedYen("expense", 800)).toBe("−800円");
    expect(formatYen(-1800)).toBe("−1,800円");
  });

  it("日付ごとにまとめる", () => {
    const groups = groupByDate([
      { date: "2026-12-25" },
      { date: "2026-12-25" },
      { date: "2026-12-24" },
    ]);
    expect(groups.map((group) => [group.date, group.items.length])).toEqual([
      ["2026-12-25", 2],
      ["2026-12-24", 1],
    ]);
  });
});

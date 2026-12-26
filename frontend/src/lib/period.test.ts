import { describe, expect, it } from "vitest";
import { periodLabel } from "./period";

describe("期間の見出し", () => {
  it("選んだ月を最後の月にする", () => {
    expect(periodLabel("2026-12", "1")).toBe("2026年12月");
    expect(periodLabel("2026-12", "6")).toBe("2026年7月〜2026年12月");
    expect(periodLabel("2026-03", "12")).toBe("2025年4月〜2026年3月");
    expect(periodLabel("2026-12", "all")).toBe("全期間");
  });
});

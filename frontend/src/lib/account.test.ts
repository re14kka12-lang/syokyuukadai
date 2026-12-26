import { describe, expect, it } from "vitest";
import { withBalance } from "./account";

describe("口座の残高", () => {
  it("入金と出金を順に反映する", () => {
    const rows = withBalance(1000, [
      { direction: "out", amount: 1500 },
      { direction: "in", amount: 3000 },
    ]);
    expect(rows.map((row) => row.balance)).toEqual([-500, 2500]);
  });
});

import { describe, expect, it } from "vitest";
import { validateTransaction } from "./validate";

const valid = { date: "2026-12-25", amount: "800", categoryId: "1", memo: "" };

describe("収支の入力チェック", () => {
  it("正しい入力はエラーなし", () => {
    expect(validateTransaction(valid)).toEqual({});
  });

  it("金額は1以上999,999,999以下の整数だけ", () => {
    for (const amount of ["", "0", "-1", "1.5", "1e3", "1000000000"]) {
      expect(validateTransaction({ ...valid, amount }).amount, amount).toBeDefined();
    }
    expect(validateTransaction({ ...valid, amount: "999999999" })).toEqual({});
  });

  it("未入力と文字数超過を項目ごとに返す", () => {
    const errors = validateTransaction({
      date: "",
      amount: "1",
      categoryId: "",
      memo: "あ".repeat(101),
    });
    expect(Object.keys(errors)).toEqual(["date", "categoryId", "memo"]);
  });
});

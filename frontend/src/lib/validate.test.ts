import { describe, expect, it } from "vitest";
import {
  validateAccount,
  validateAccountEntry,
  validateBalance,
  validateCategoryName,
  validatePasscode,
  validatePassword,
  validateTransaction,
  validateUsername,
} from "./validate";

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

describe("日付の入力チェック", () => {
  it("1900年から2100年まで", () => {
    for (const date of ["", "1899-12-31", "2101-01-01"]) {
      expect(validateTransaction({ ...valid, date }).date, date).toBeDefined();
    }
    for (const date of ["1900-01-01", "2100-12-31"]) {
      expect(validateTransaction({ ...valid, date }), date).toEqual({});
    }
  });
});

describe("名前と残高の入力チェック", () => {
  it("名前は前後の空白を除いて数える", () => {
    expect(validateCategoryName("  ")).toBeDefined();
    expect(validateCategoryName("あ".repeat(21))).toBeDefined();
    expect(validateCategoryName(` ${"あ".repeat(20)} `)).toBeUndefined();
    expect(validateAccount({ name: "あ".repeat(31), openingBalance: "0" }).name).toBeDefined();
  });

  it("残高は0以上999,999,999以下の整数", () => {
    for (const value of ["", "-1", "1.5", "1000000000"]) {
      expect(validateBalance(value), value).toBeDefined();
    }
    expect(validateBalance("0")).toBeUndefined();
    expect(validateBalance("999999999")).toBeUndefined();
  });

  it("口座の明細は、カテゴリなしで確認する", () => {
    expect(validateAccountEntry({ date: "2026-12-25", amount: "1", memo: "" })).toEqual({});
    expect(Object.keys(validateAccountEntry({ date: "", amount: "0", memo: "" }))).toEqual([
      "date",
      "amount",
    ]);
  });
});

describe("ユーザーネーム、パスワード、パスコードの入力チェック", () => {
  it("ユーザーネームは全角を半角にそろえて確認する", () => {
    expect(validateUsername(" ＴＡＲＯ ")).toBeUndefined();
    expect(validateUsername("はなこー")).toBeUndefined();
    for (const name of ["ab", "a b c", "taro@example.com", "a".repeat(31)]) {
      expect(validateUsername(name), name).toBeDefined();
    }
  });

  it("文字数、バイト数、英字と数字", () => {
    for (const value of ["", "abc123", "abcdefghij", "1234567890", `a1${"あ".repeat(24)}`]) {
      expect(validatePassword(value), value).toBeDefined();
    }
    expect(validatePassword("Sakura-2026")).toBeUndefined();
    expect(validatePasscode("kuma-482")).toBeUndefined();
    expect(validatePasscode("kuma-48")).toBeDefined();
  });
});

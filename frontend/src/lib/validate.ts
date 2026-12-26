import type { FieldErrors } from "./types";

export const MAX_AMOUNT = 999_999_999;

export type TransactionInput = {
  date: string;
  amount: string;
  categoryId: string;
  memo: string;
};

export function validateTransaction(input: TransactionInput) {
  const errors: FieldErrors = {};
  const amount = Number(input.amount);

  if (!input.date) errors.date = "日付を入力してください";
  if (!/^\d+$/.test(input.amount) || amount < 1 || amount > MAX_AMOUNT) {
    errors.amount = "金額は1以上999,999,999以下の整数で入力してください";
  }
  if (!input.categoryId) errors.categoryId = "カテゴリを選んでください";
  if ([...input.memo].length > 100) errors.memo = "メモは100文字以内で入力してください";

  return errors;
}

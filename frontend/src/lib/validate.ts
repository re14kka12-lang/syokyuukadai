import type { FieldErrors } from "./types";

export const MAX_AMOUNT = 999_999_999;

// サーバーの範囲(backend/app/models/concerns/dated.rb)とそろえる
export const DATE_MIN = "1900-01-01";
export const DATE_MAX = "2100-12-31";

/** 問題があれば理由を返す */
export function validateDate(date: string) {
  if (!date) return "日付を入力してください";
  if (date < DATE_MIN || date > DATE_MAX) return "日付は1900年から2100年までで入力してください";
}

export type TransactionInput = {
  date: string;
  amount: string;
  categoryId: string;
  memo: string;
};

export function validateTransaction(input: TransactionInput) {
  const errors: FieldErrors = {};
  const amount = Number(input.amount);

  const date = validateDate(input.date);
  if (date) errors.date = date;
  if (!/^\d+$/.test(input.amount) || amount < 1 || amount > MAX_AMOUNT) {
    errors.amount = "金額は1以上999,999,999以下の整数で入力してください";
  }
  if (!input.categoryId) errors.categoryId = "カテゴリを選んでください";
  if ([...input.memo].length > 100) errors.memo = "メモは100文字以内で入力してください";

  return errors;
}

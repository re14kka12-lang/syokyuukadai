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

// 以下の上限と文言は、サーバーの確認(backend/app/models、app/validators)とそろえる
const length = (text: string) => [...text].length;

/** 前後の空白を除いて、1文字以上 max 文字以下 */
function validateName(name: string, label: string, max: number) {
  if (!name.trim()) return `${label}を入力してください`;
  if (length(name.trim()) > max) return `${label}は${max}文字以内で入力してください`;
}

export const validateCategoryName = (name: string) => validateName(name, "カテゴリ名", 20);

/** 現在の残高と、口座の最初の残高は 0 以上 */
export function validateBalance(value: string, label = "残高") {
  if (!/^\d+$/.test(value) || Number(value) > MAX_AMOUNT) {
    return `${label}は0以上999,999,999以下の整数で入力してください`;
  }
}

export function validateAccount(input: { name: string; openingBalance: string }) {
  const errors: FieldErrors = {};
  const name = validateName(input.name, "口座名", 30);
  const opening = validateBalance(input.openingBalance, "最初の残高");
  if (name) errors.name = name;
  if (opening) errors.openingBalance = opening;
  return errors;
}

export function validateAccountEntry(input: { date: string; amount: string; memo: string }) {
  // 日付、金額、メモの条件は収支と同じ
  return validateTransaction({ ...input, categoryId: "-" });
}

export function validateUsername(input: string) {
  const name = input.normalize("NFKC").trim().toLowerCase();
  if (length(name) < 3 || length(name) > 30) return "ユーザーネームは3〜30文字にしてください";
  if (!/^[\p{L}\p{N}_-]+$/u.test(name)) {
    return "ユーザーネームに使えるのは、文字、数字、_、- です";
  }
}

export const validateRequired = (value: string, label: string) =>
  value ? undefined : `${label}を入力してください`;

/** よく使われる値かどうかなど、残りの確認はサーバーで行う */
function validateSecret(value: string, label: string, min: number) {
  if (!value) return `${label}を入力してください`;
  if (length(value) < min) return `${label}は${min}文字以上にしてください`;
  if (new TextEncoder().encode(value).length > 72) return `${label}が長すぎます`;
  if (!/[A-Za-z]/.test(value) || !/\d/.test(value)) {
    return `${label}は英字と数字の両方を使ってください`;
  }
}

export const validatePassword = (value: string) => validateSecret(value, "パスワード", 10);
export const validatePasscode = (value: string) => validateSecret(value, "パスコード", 8);

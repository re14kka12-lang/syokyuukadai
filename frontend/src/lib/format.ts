import type { EntryType } from "./types";

const pad = (value: number) => String(value).padStart(2, "0");

export const toMonth = (date: Date) => `${date.getFullYear()}-${pad(date.getMonth() + 1)}`;

export const toDateText = (date: Date) => `${toMonth(date)}-${pad(date.getDate())}`;

/** "2026-12" を delta か月ずらす */
export function shiftMonth(month: string, delta: number) {
  const [year, number] = month.split("-").map(Number);
  return toMonth(new Date(year, number - 1 + delta, 1));
}

export function monthLabel(month: string) {
  const [year, number] = month.split("-").map(Number);
  return `${year}年${number}月`;
}

export function dayLabel(date: string) {
  const [, month, day] = date.split("-").map(Number);
  return `${month}月${day}日`;
}

export const formatYen = (amount: number) =>
  `${amount < 0 ? "−" : ""}${Math.abs(amount).toLocaleString("ja-JP")}円`;

/** 色だけに頼らないように、収入は「＋」、支出は「−」を付ける */
export const signedYen = (type: EntryType, amount: number) =>
  `${type === "income" ? "＋" : "−"}${formatYen(amount)}`;

/** 新しい順に並んだ明細を、順番を保ったまま日付ごとにまとめる */
export function groupByDate<T extends { date: string }>(items: T[]) {
  const groups: { date: string; items: T[] }[] = [];
  for (const item of items) {
    const last = groups.at(-1);
    if (last?.date === item.date) last.items.push(item);
    else groups.push({ date: item.date, items: [item] });
  }
  return groups;
}

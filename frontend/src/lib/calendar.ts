import type { Transaction } from "./types";

export const WEEKDAYS = ["日", "月", "火", "水", "木", "金", "土"];

/** 日曜始まりのマス目。月の範囲外は null */
export function calendarCells(month: string) {
  const [year, number] = month.split("-").map(Number);
  const offset = new Date(year, number - 1, 1).getDay();
  const days = new Date(year, number, 0).getDate();
  const cells: (string | null)[] = Array(offset).fill(null);
  for (let day = 1; day <= days; day++) cells.push(`${month}-${String(day).padStart(2, "0")}`);
  while (cells.length % 7 !== 0) cells.push(null);
  return cells;
}

/** 日付ごとの収入と支出の合計 */
export function dailyTotals(items: Pick<Transaction, "date" | "type" | "amount">[]) {
  const totals = new Map<string, { income: number; expense: number }>();
  for (const item of items) {
    const day = totals.get(item.date) ?? { income: 0, expense: 0 };
    day[item.type] += item.amount;
    totals.set(item.date, day);
  }
  return totals;
}

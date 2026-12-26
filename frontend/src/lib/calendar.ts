import type { EntryType, Transaction } from "./types";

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

type Entry = {
  categoryId: number;
  name: string;
  color: string;
  type: EntryType;
  amount: number;
};

/** 日付ごとに、カテゴリ単位で合計する。支出を先に、金額の大きい順に並べる */
export function dailyEntries(
  items: Pick<
    Transaction,
    "date" | "type" | "amount" | "categoryId" | "categoryName" | "categoryColor"
  >[],
) {
  const days = new Map<string, Entry[]>();
  for (const item of items) {
    const list = days.get(item.date) ?? [];
    const found = list.find((entry) => entry.categoryId === item.categoryId);
    if (found) {
      found.amount += item.amount;
    } else {
      const { categoryId, categoryName: name, categoryColor: color, type, amount } = item;
      list.push({ categoryId, name, color, type, amount });
    }
    days.set(item.date, list);
  }
  for (const list of days.values()) {
    list.sort((a, b) => a.type.localeCompare(b.type) || b.amount - a.amount);
  }
  return days;
}

import { monthLabel, shiftMonth } from "./format";

export const PERIODS = [
  { value: "1", label: "1ヶ月" },
  { value: "6", label: "半年" },
  { value: "12", label: "1年" },
  { value: "all", label: "全期間" },
] as const;

export type Period = (typeof PERIODS)[number]["value"];

/** 期間は、選んでいる月を最後の月とする */
export function periodLabel(month: string, period: Period) {
  if (period === "all") return "全期間";
  if (period === "1") return monthLabel(month);
  return `${monthLabel(shiftMonth(month, 1 - Number(period)))}〜${monthLabel(month)}`;
}

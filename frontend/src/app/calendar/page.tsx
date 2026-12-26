"use client";

import Link from "next/link";
import { useState } from "react";
import { BottomNav } from "@/components/BottomNav";
import { MonthSwitcher, useMonth } from "@/components/MonthProvider";
import { useApi } from "@/lib/api";
import { calendarCells, dailyTotals, WEEKDAYS } from "@/lib/calendar";
import { dayLabel, signedYen } from "@/lib/format";
import type { Transaction } from "@/lib/types";
import { useToday } from "@/lib/useClientDate";

export default function CalendarPage() {
  const { month } = useMonth();
  const today = useToday();
  const [picked, setPicked] = useState("");
  const { data, error } = useApi<Transaction[]>(month ? `/api/transactions?month=${month}` : null);

  // 別の月に切り替えたら、今日(なければ1日)を選ぶ
  const selected = [picked, today].find((date) => date.startsWith(month)) ?? `${month}-01`;
  const totals = dailyTotals(data ?? []);
  const items = data?.filter((item) => item.date === selected);

  return (
    <>
      <MonthSwitcher />
      {error && <p className="error">{error}</p>}
      {month && (
        <>
          <div className="calendar">
            {WEEKDAYS.map((weekday) => (
              <span key={weekday} className="weekday">
                {weekday}
              </span>
            ))}
            {calendarCells(month).map((date, index) => {
              if (!date) return <span key={index} />;
              const total = totals.get(date);
              return (
                <button
                  key={date}
                  type="button"
                  className={date === today ? "day today" : "day"}
                  aria-pressed={date === selected}
                  onClick={() => setPicked(date)}
                >
                  <span>{Number(date.slice(8))}</span>
                  {!!total?.income && (
                    <span className="income">＋{total.income.toLocaleString("ja-JP")}</span>
                  )}
                  {!!total?.expense && (
                    <span className="expense">−{total.expense.toLocaleString("ja-JP")}</span>
                  )}
                </button>
              );
            })}
          </div>

          <h2>{dayLabel(selected)}の内訳</h2>
          {items?.length === 0 && <p>記録はありません</p>}
          <ul className="rows">
            {items?.map((item) => (
              <li key={item.id}>
                <Link href={`/transactions/${item.id}/edit`} className="row">
                  <span>{item.categoryName}</span>
                  <span className="grow memo">{item.memo}</span>
                  <span className={item.type}>{signedYen(item.type, item.amount)}</span>
                </Link>
              </li>
            ))}
          </ul>
        </>
      )}
      <BottomNav addHref={month ? `/transactions/new?date=${selected}` : undefined} />
    </>
  );
}

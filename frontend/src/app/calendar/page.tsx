"use client";

import Link from "next/link";
import { useState } from "react";
import { BottomNav } from "@/components/BottomNav";
import { CategoryBadge } from "@/components/CategoryBadge";
import { MonthSwitcher, useMonth } from "@/components/MonthProvider";
import { useApi } from "@/lib/api";
import { calendarCells, dailyEntries, WEEKDAYS } from "@/lib/calendar";
import { tint } from "@/lib/colors";
import { dayLabel, signedYen } from "@/lib/format";
import { holidaysOf } from "@/lib/holidays";
import type { Transaction } from "@/lib/types";
import { useToday } from "@/lib/useClientDate";

// 1日のマスに表示するカテゴリの数
const MAX_ENTRIES = 4;

/** 日曜日は赤(rest)、土曜日は青(saturday) */
const weekendClass = (weekday: number) =>
  weekday === 0 ? "rest" : weekday === 6 ? "saturday" : "";

export default function CalendarPage() {
  const { month } = useMonth();
  const today = useToday();
  const [picked, setPicked] = useState("");
  const { data, error } = useApi<Transaction[]>(month ? `/api/transactions?month=${month}` : null);

  // 別の月に切り替えたら、今日(なければ1日)を選ぶ
  const selected = [picked, today].find((date) => date.startsWith(month)) ?? `${month}-01`;
  const entries = dailyEntries(data ?? []);
  const holidays = holidaysOf(Number(month.slice(0, 4)));
  const items = data?.filter((item) => item.date === selected);

  return (
    <>
      <MonthSwitcher />
      {error && <p className="error">{error}</p>}
      {month && (
        <>
          <div className="calendar">
            {WEEKDAYS.map((weekday, index) => (
              <span key={weekday} className={`weekday ${weekendClass(index)}`}>
                {weekday}
              </span>
            ))}
            {calendarCells(month).map((date, index) => {
              if (!date) return <span key={index} />;
              const list = entries.get(date) ?? [];
              const holiday = holidays.get(date);
              // マスは日曜日から始まるので、並びの位置が曜日になる
              const color = holiday ? "rest" : weekendClass(index % 7);
              return (
                <button
                  key={date}
                  type="button"
                  className={["day", color, date === today && "today"].filter(Boolean).join(" ")}
                  title={holiday}
                  aria-pressed={date === selected}
                  onClick={() => setPicked(date)}
                >
                  <span className="number">{Number(date.slice(8))}</span>
                  {list.slice(0, MAX_ENTRIES).map((entry) => (
                    <span key={entry.categoryId} className="entry" style={tint(entry.color)}>
                      <span>{entry.name}</span>
                      <span className={`entry-amount ${entry.type}`}>
                        {entry.type === "income" ? "+" : "-"}
                        {entry.amount.toLocaleString("ja-JP")}
                      </span>
                    </span>
                  ))}
                  {list.length > MAX_ENTRIES && <span>他{list.length - MAX_ENTRIES}件</span>}
                </button>
              );
            })}
          </div>

          <h2>
            {dayLabel(selected)}の内訳
            {holidays.has(selected) && `（${holidays.get(selected)}）`}
          </h2>
          {items?.length === 0 && <p>記録はありません</p>}
          <ul className="rows">
            {items?.map((item) => (
              <li key={item.id}>
                <Link href={`/transactions/${item.id}/edit`} className="row">
                  <CategoryBadge name={item.categoryName} color={item.categoryColor} />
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

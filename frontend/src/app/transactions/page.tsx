"use client";

import Link from "next/link";
import { useState } from "react";
import { BottomNav } from "@/components/BottomNav";
import { CategoryBadge } from "@/components/CategoryBadge";
import { MonthSwitcher, useMonth } from "@/components/MonthProvider";
import { useApi } from "@/lib/api";
import { dayLabel, groupByDate, monthLabel, signedYen } from "@/lib/format";
import type { Category, Transaction } from "@/lib/types";
import { useDebounced } from "@/lib/useDebounced";

export default function TransactionsPage() {
  const { month, period } = useMonth();
  const [categoryId, setCategoryId] = useState("");
  const [keyword, setKeyword] = useState("");
  const categories = useApi<Category[]>("/api/categories");
  const q = useDebounced(keyword);
  const query = new URLSearchParams({ month, period, categoryId, q });
  const { data, error } = useApi<Transaction[]>(month ? `/api/transactions?${query}` : null);

  return (
    <>
      <MonthSwitcher withPeriod />
      <div className="filters">
        <select
          value={categoryId}
          onChange={(e) => setCategoryId(e.target.value)}
          aria-label="カテゴリで絞り込む"
        >
          <option value="">すべてのカテゴリ</option>
          {categories.data?.map((category) => (
            <option key={category.id} value={category.id}>
              {category.type === "income" ? "収入" : "支出"}：{category.name}
            </option>
          ))}
        </select>
        <input
          type="search"
          value={keyword}
          onChange={(e) => setKeyword(e.target.value)}
          placeholder="メモ検索"
          aria-label="メモで検索する"
        />
      </div>

      {error && <p className="error">{error}</p>}
      {data?.length === 0 && <p>記録はありません</p>}
      {data &&
        groupByDate(data).map((group) => (
          <section key={group.date}>
            <h2>
              {period === "1"
                ? dayLabel(group.date)
                : `${monthLabel(group.date.slice(0, 7))}${Number(group.date.slice(8))}日`}
            </h2>
            <ul className="rows">
              {group.items.map((item) => (
                <li key={item.id}>
                  <Link href={`/transactions/${item.id}/edit`} className="row">
                    <CategoryBadge name={item.categoryName} color={item.categoryColor} />
                    <span className="grow memo">{item.memo}</span>
                    <span className={item.type}>{signedYen(item.type, item.amount)}</span>
                  </Link>
                </li>
              ))}
            </ul>
          </section>
        ))}
      <BottomNav addHref="/transactions/new" />
    </>
  );
}

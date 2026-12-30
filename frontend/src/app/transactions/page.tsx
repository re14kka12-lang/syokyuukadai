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

// 一度に表示する件数。続きは「さらに表示」で読み込む
const PAGE_SIZE = 100;

export default function TransactionsPage() {
  const { month, period } = useMonth();
  const [categoryId, setCategoryId] = useState("");
  const [keyword, setKeyword] = useState("");
  const categories = useApi<Category[]>("/api/categories");
  const q = useDebounced(keyword);
  const filters = new URLSearchParams({ month, period, categoryId, q }).toString();
  // 条件を変えたら、最初の件数に戻す
  const [more, setMore] = useState({ filters: "", count: PAGE_SIZE });
  const count = more.filters === filters ? more.count : PAGE_SIZE;
  // 1件多く読み込んで、続きがあるかを調べる
  const { data, error } = useApi<Transaction[]>(
    month ? `/api/transactions?${filters}&limit=${count + 1}` : null,
    filters,
  );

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
        groupByDate(data.slice(0, count)).map((group) => (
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
      {data && data.length > count && (
        <button type="button" onClick={() => setMore({ filters, count: count + PAGE_SIZE })}>
          さらに表示
        </button>
      )}
      <BottomNav addHref="/transactions/new" />
    </>
  );
}

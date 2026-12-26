"use client";

import { BottomNav } from "@/components/BottomNav";
import { ExpenseChart } from "@/components/ExpenseChart";
import { MonthSwitcher, useMonth } from "@/components/MonthProvider";
import { useApi } from "@/lib/api";
import { formatYen, signedYen } from "@/lib/format";
import type { Summary } from "@/lib/types";

export default function HomePage() {
  const { month } = useMonth();
  const { data, error } = useApi<Summary>(month ? `/api/summary?month=${month}` : null);

  return (
    <>
      <MonthSwitcher />
      {error && <p className="error">{error}</p>}
      {data && (
        <>
          <dl className="totals">
            <dt>収入</dt>
            <dd className="income">{signedYen("income", data.income)}</dd>
            <dt>支出</dt>
            <dd className="expense">{signedYen("expense", data.expense)}</dd>
            <dt>残高</dt>
            <dd className={data.balance < 0 ? "expense" : undefined}>{formatYen(data.balance)}</dd>
          </dl>
          <h2>支出の内訳</h2>
          {data.expense > 0 ? (
            <ExpenseChart items={data.expenseByCategory} total={data.expense} />
          ) : (
            <p>支出の記録はありません</p>
          )}
        </>
      )}
      <BottomNav addHref="/transactions/new" />
    </>
  );
}

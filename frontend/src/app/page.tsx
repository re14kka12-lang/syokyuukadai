"use client";

import { BottomNav } from "@/components/BottomNav";
import { CurrentBalance } from "@/components/CurrentBalance";
import { ExpenseChart } from "@/components/ExpenseChart";
import { MonthlyChart } from "@/components/MonthlyChart";
import { MonthSwitcher, useMonth } from "@/components/MonthProvider";
import { useApi } from "@/lib/api";
import { formatYen, signedYen } from "@/lib/format";
import type { Summary } from "@/lib/types";

export default function HomePage() {
  const { month, period } = useMonth();
  const { data, error } = useApi<Summary>(
    month ? `/api/summary?month=${month}&period=${period}` : null,
  );

  return (
    <>
      <CurrentBalance />
      <MonthSwitcher withPeriod />
      {error && <p className="error">{error}</p>}
      {data && (
        <>
          <dl className="totals">
            <dt>収入</dt>
            <dd className="income">{signedYen("income", data.income)}</dd>
            <dt>支出</dt>
            <dd className="expense">{signedYen("expense", data.expense)}</dd>
            <dt>収支（収入−支出）</dt>
            <dd className={data.balance < 0 ? "expense" : undefined}>{formatYen(data.balance)}</dd>
          </dl>
          <h2>支出の内訳</h2>
          {data.expense > 0 ? (
            <ExpenseChart items={data.expenseByCategory} total={data.expense} />
          ) : (
            <p>支出の記録はありません</p>
          )}
          {period !== "1" && data.monthly.length > 0 && (
            <>
              <h2>月ごとの推移</h2>
              <MonthlyChart months={data.monthly} />
            </>
          )}
        </>
      )}
      <BottomNav addHref="/transactions/new" />
    </>
  );
}

import { monthLabel, signedYen } from "@/lib/format";
import type { Summary } from "@/lib/types";

/** 月ごとの収入と支出を、横棒の長さで比べる */
export function MonthlyChart({ months }: { months: Summary["monthly"] }) {
  const max = Math.max(1, ...months.flatMap((m) => [m.income, m.expense]));

  return (
    <ul className="rows">
      {[...months].reverse().map((item) => (
        <li key={item.month} className="monthly">
          <strong>{monthLabel(item.month)}</strong>
          {(["income", "expense"] as const).map((type) => (
            <div key={type} className="bar-row">
              <span className="bar-track">
                <span className={`bar ${type}`} style={{ width: `${(item[type] / max) * 100}%` }} />
              </span>
              <span className={type}>{signedYen(type, item[type])}</span>
            </div>
          ))}
        </li>
      ))}
    </ul>
  );
}

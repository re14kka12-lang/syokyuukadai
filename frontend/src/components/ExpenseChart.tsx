import { formatYen } from "@/lib/format";
import type { Summary } from "@/lib/types";

const COLORS = ["#4c78a8", "#f58518", "#54a24b", "#e45756", "#72b7b2", "#b279a2", "#9d755d"];

export function ExpenseChart({
  items,
  total,
}: {
  items: Summary["expenseByCategory"];
  total: number;
}) {
  const slices = items.map((item, index) => {
    const before = items.slice(0, index).reduce((sum, other) => sum + other.amount, 0);
    return {
      ...item,
      color: COLORS[index % COLORS.length],
      start: (before / total) * 100,
      end: ((before + item.amount) / total) * 100,
    };
  });
  const gradient = slices.map((s) => `${s.color} ${s.start}% ${s.end}%`).join(", ");

  return (
    <>
      <div
        className="pie"
        style={{ background: `conic-gradient(${gradient})` }}
        role="img"
        aria-label="支出の内訳の円グラフ"
      />
      <ul className="rows">
        {slices.map((slice) => (
          <li key={slice.categoryId} className="row">
            <span className="swatch" style={{ background: slice.color }} />
            <span className="grow">{slice.name}</span>
            <span>{formatYen(slice.amount)}</span>
            <span className="percent">{Math.round((slice.amount / total) * 100)}%</span>
          </li>
        ))}
      </ul>
    </>
  );
}

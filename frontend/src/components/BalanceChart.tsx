import { formatYen } from "@/lib/format";

const WIDTH = 300;
const HEIGHT = 80;

/** 残高の移り変わり。scheduledFrom 番目より後は予定なので点線にする */
export function BalanceChart({
  balances,
  scheduledFrom,
}: {
  balances: number[];
  scheduledFrom: number;
}) {
  const max = Math.max(0, ...balances);
  const min = Math.min(0, ...balances);
  const range = max - min || 1;
  const x = (index: number) => (index / Math.max(1, balances.length - 1)) * WIDTH;
  const y = (value: number) => HEIGHT - ((value - min) / range) * HEIGHT;
  const line = (from: number, to: number) =>
    balances
      .slice(from, to)
      .map((value, index) => `${x(from + index)},${y(value)}`)
      .join(" ");

  return (
    <figure className="secret chart">
      <svg viewBox={`0 -4 ${WIDTH} ${HEIGHT + 8}`} role="img" aria-label="残高の推移">
        <line className="zero" x1="0" x2={WIDTH} y1={y(0)} y2={y(0)} />
        <polyline points={line(0, scheduledFrom)} />
        <polyline className="scheduled" points={line(scheduledFrom - 1, balances.length)} />
      </svg>
      <figcaption>
        残高の推移（最大 {formatYen(Math.max(...balances))}／最小 {formatYen(Math.min(...balances))}
        ）。点線は予定
      </figcaption>
    </figure>
  );
}

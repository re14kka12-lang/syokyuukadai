"use client";

import { createContext, useContext, useState } from "react";
import { shiftMonth } from "@/lib/format";
import { type Period, periodLabel, PERIODS } from "@/lib/period";
import { useToday } from "@/lib/useClientDate";

type MonthState = {
  month: string;
  shift: (delta: number) => void;
  period: Period;
  setPeriod: (period: Period) => void;
};

const MonthContext = createContext<MonthState>({
  month: "",
  shift: () => {},
  period: "1",
  setPeriod: () => {},
});

/** 画面をまたいで、選んだ月と期間を共有する */
export function MonthProvider({ children }: { children: React.ReactNode }) {
  const current = useToday().slice(0, 7);
  const [selected, setSelected] = useState("");
  const [period, setPeriod] = useState<Period>("1");
  const month = selected || current;
  const shift = (delta: number) => setSelected(shiftMonth(month, delta));

  return <MonthContext value={{ month, shift, period, setPeriod }}>{children}</MonthContext>;
}

export const useMonth = () => useContext(MonthContext);

/** withPeriod を指定すると、期間の切り替えも表示する */
export function MonthSwitcher({ withPeriod = false }: { withPeriod?: boolean }) {
  const { month, shift, period, setPeriod } = useMonth();
  if (!month) return null;
  const shown = withPeriod ? period : "1";
  // 表示している期間の月数ずつ進む(全期間ではボタンを出さない)
  const step = Number(shown);

  return (
    <>
      {withPeriod && (
        <div className="toggle">
          {PERIODS.map((option) => (
            <button
              key={option.value}
              type="button"
              aria-pressed={period === option.value}
              onClick={() => setPeriod(option.value)}
            >
              {option.label}
            </button>
          ))}
        </div>
      )}
      <header className="month">
        {shown !== "all" && (
          <button type="button" onClick={() => shift(-step)} aria-label="前の期間">
            ＜
          </button>
        )}
        <h1>{periodLabel(month, shown)}</h1>
        {shown !== "all" && (
          <button type="button" onClick={() => shift(step)} aria-label="次の期間">
            ＞
          </button>
        )}
      </header>
    </>
  );
}

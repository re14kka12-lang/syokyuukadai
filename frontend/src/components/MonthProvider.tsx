"use client";

import { createContext, useContext, useState } from "react";
import { monthLabel, shiftMonth } from "@/lib/format";
import { useToday } from "@/lib/useClientDate";

type MonthState = { month: string; shift: (delta: number) => void };

const MonthContext = createContext<MonthState>({ month: "", shift: () => {} });

/** ホームと一覧で、選んだ月を共有する */
export function MonthProvider({ children }: { children: React.ReactNode }) {
  const current = useToday().slice(0, 7);
  const [selected, setSelected] = useState("");
  const month = selected || current;
  const shift = (delta: number) => setSelected(shiftMonth(month, delta));

  return <MonthContext value={{ month, shift }}>{children}</MonthContext>;
}

export const useMonth = () => useContext(MonthContext);

export function MonthSwitcher() {
  const { month, shift } = useMonth();
  if (!month) return null;

  return (
    <header className="month">
      <button type="button" onClick={() => shift(-1)} aria-label="前の月">
        ＜
      </button>
      <h1>{monthLabel(month)}</h1>
      <button type="button" onClick={() => shift(1)} aria-label="次の月">
        ＞
      </button>
    </header>
  );
}

export type AccountEntry = {
  id: number;
  date: string;
  direction: "in" | "out";
  amount: number;
  memo: string;
  scheduled: boolean;
};

export type Account = {
  id: number;
  name: string;
  openingBalance: number;
  balance: number;
  scheduledIn: number;
  scheduledOut: number;
  projected: number;
  entries: AccountEntry[];
};

/** 日付の古い順の明細に、その時点の残高を付ける */
export function withBalance<T extends Pick<AccountEntry, "direction" | "amount">>(
  opening: number,
  entries: T[],
) {
  let balance = opening;
  return entries.map((entry) => {
    balance += entry.direction === "in" ? entry.amount : -entry.amount;
    return { ...entry, balance };
  });
}

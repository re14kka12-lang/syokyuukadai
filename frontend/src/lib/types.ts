export type EntryType = "income" | "expense";

export type Category = { id: number; name: string; type: EntryType };

export type Transaction = {
  id: number;
  date: string;
  type: EntryType;
  amount: number;
  categoryId: number;
  categoryName: string;
  memo: string;
  createdAt: string;
};

export type Summary = {
  income: number;
  expense: number;
  balance: number;
  expenseByCategory: { categoryId: number; name: string; amount: number }[];
};

export type FieldErrors = Partial<Record<string, string>>;

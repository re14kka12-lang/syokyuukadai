export type EntryType = "income" | "expense";

export type Category = { id: number; name: string; type: EntryType; color: string };

export type Transaction = {
  id: number;
  date: string;
  type: EntryType;
  amount: number;
  categoryId: number;
  categoryName: string;
  categoryColor: string;
  memo: string;
  createdAt: string;
};

export type Summary = {
  income: number;
  expense: number;
  balance: number;
  expenseByCategory: { categoryId: number; name: string; color: string; amount: number }[];
  monthly: { month: string; income: number; expense: number }[];
};

export type FieldErrors = Partial<Record<string, string>>;

export type Me = { email: string; verified: boolean; pendingEmail: string | null };

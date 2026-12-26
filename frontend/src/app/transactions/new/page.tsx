"use client";

import { TransactionForm } from "@/components/TransactionForm";
import { useToday } from "@/lib/useClientDate";

export default function NewTransactionPage() {
  const today = useToday();

  return today ? <TransactionForm today={today} /> : null;
}

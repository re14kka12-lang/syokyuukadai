"use client";

import Link from "next/link";
import { useParams } from "next/navigation";
import { TransactionForm } from "@/components/TransactionForm";
import { useApi } from "@/lib/api";
import type { Transaction } from "@/lib/types";

export default function EditTransactionPage() {
  const { id } = useParams<{ id: string }>();
  const { data, error } = useApi<Transaction>(`/api/transactions/${encodeURIComponent(id)}`);

  if (error) {
    return (
      <>
        <p className="error">{error}</p>
        <Link href="/transactions">一覧に戻る</Link>
      </>
    );
  }

  return data ? <TransactionForm transaction={data} today={data.date} /> : null;
}

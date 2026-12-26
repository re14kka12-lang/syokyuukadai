"use client";

import { useSearchParams } from "next/navigation";
import { Suspense } from "react";
import { TransactionForm } from "@/components/TransactionForm";
import { useToday } from "@/lib/useClientDate";

/** カレンダーから開いた場合は、選んでいた日付を初期値にする */
function NewTransaction() {
  const today = useToday();
  const date = useSearchParams().get("date") ?? "";

  if (!today) return null;
  return <TransactionForm today={/^\d{4}-\d{2}-\d{2}$/.test(date) ? date : today} />;
}

export default function NewTransactionPage() {
  return (
    <Suspense>
      <NewTransaction />
    </Suspense>
  );
}

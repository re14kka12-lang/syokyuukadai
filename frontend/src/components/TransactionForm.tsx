"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { TypeToggle } from "./TypeToggle";
import { ApiError, request, useApi } from "@/lib/api";
import type { Category, EntryType, FieldErrors, Transaction } from "@/lib/types";
import { DATE_MAX, DATE_MIN, validateTransaction } from "@/lib/validate";

export function TransactionForm({
  transaction,
  today,
}: {
  transaction?: Transaction;
  today: string;
}) {
  const router = useRouter();
  const categories = useApi<Category[]>("/api/categories");
  const [type, setType] = useState<EntryType>(transaction?.type ?? "expense");
  const [date, setDate] = useState(transaction?.date ?? today);
  const [amount, setAmount] = useState(transaction ? String(transaction.amount) : "");
  const [categoryId, setCategoryId] = useState(transaction ? String(transaction.categoryId) : "");
  const [memo, setMemo] = useState(transaction?.memo ?? "");
  const [errors, setErrors] = useState<FieldErrors>({});
  const [message, setMessage] = useState("");
  const [sending, setSending] = useState(false);

  // 元の画面に戻る。直接開いた場合はホームへ
  const leave = () => (window.history.length > 1 ? router.back() : router.push("/"));

  async function send(action: () => Promise<unknown>, failure: string) {
    setSending(true);
    setMessage("");
    try {
      await action();
      leave();
    } catch (error) {
      if (error instanceof ApiError && error.status === 400) setErrors(error.errors);
      else if (error instanceof ApiError && error.status === 404) {
        setMessage("データが見つかりません");
      } else setMessage(failure);
      setSending(false);
    }
  }

  function save(event: React.FormEvent) {
    event.preventDefault();
    const found = validateTransaction({ date, amount, categoryId, memo });
    setErrors(found);
    if (Object.keys(found).length > 0) return;

    const body = { date, type, amount: Number(amount), categoryId: Number(categoryId), memo };
    send(
      () =>
        transaction
          ? request(`/api/transactions/${transaction.id}`, "PUT", body)
          : request("/api/transactions", "POST", body),
      "保存できませんでした",
    );
  }

  function remove() {
    if (!window.confirm("この記録を削除しますか？")) return;
    send(() => request(`/api/transactions/${transaction?.id}`, "DELETE"), "削除できませんでした");
  }

  const fieldError = (name: string) => errors[name] && <p className="error">{errors[name]}</p>;

  return (
    <>
      <header className="title">
        <button type="button" onClick={leave}>
          ← 戻る
        </button>
        <h1>{transaction ? "収支の編集" : "収支の登録"}</h1>
      </header>

      <form onSubmit={save} noValidate>
        <TypeToggle
          value={type}
          onChange={(next) => {
            if (next === type) return;
            setType(next);
            setCategoryId("");
          }}
        />

        <label>
          日付
          <input
            type="date"
            min={DATE_MIN}
            max={DATE_MAX}
            value={date}
            onChange={(e) => setDate(e.target.value)}
          />
        </label>
        {fieldError("date")}

        <label>
          金額（円）
          <input inputMode="numeric" value={amount} onChange={(e) => setAmount(e.target.value)} />
        </label>
        {fieldError("amount")}

        <label>
          カテゴリ
          <select value={categoryId} onChange={(e) => setCategoryId(e.target.value)}>
            <option value="">選択してください</option>
            {categories.data
              ?.filter((category) => category.type === type)
              .map((category) => (
                <option key={category.id} value={category.id}>
                  {category.name}
                </option>
              ))}
          </select>
        </label>
        {fieldError("categoryId")}
        {categories.error && <p className="error">{categories.error}</p>}

        <label>
          メモ
          <input value={memo} onChange={(e) => setMemo(e.target.value)} />
        </label>
        {fieldError("memo")}

        {message && <p className="error">{message}</p>}
        <button type="submit" className="primary" disabled={sending}>
          保存
        </button>
        {transaction && (
          <button type="button" className="danger" onClick={remove} disabled={sending}>
            削除
          </button>
        )}
      </form>
    </>
  );
}

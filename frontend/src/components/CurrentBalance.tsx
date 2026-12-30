"use client";

import { useEffect, useState } from "react";
import { ApiError, request, useApi } from "@/lib/api";
import { formatYen } from "@/lib/format";
import { useSubmit } from "@/lib/useSubmit";
import { validateBalance } from "@/lib/validate";

type Balance = { configured: boolean; balance: number | null };

/** 現在の残高。「表示」を押すまではモザイクにする */
export function CurrentBalance() {
  const { data, error, reload } = useApi<Balance>("/api/balance");
  const [revealed, setRevealed] = useState(false);
  const [editing, setEditing] = useState(false);
  const [input, setInput] = useState("");
  const [message, setMessage] = useState("");
  const { sending, run } = useSubmit();

  // 別の画面やタブに移ったら、モザイクに戻す
  useEffect(() => {
    const hide = () => {
      setRevealed(false);
      setEditing(false);
      setInput("");
    };
    const hidden = () => document.hidden && hide();
    document.addEventListener("visibilitychange", hidden);
    return () => {
      document.removeEventListener("visibilitychange", hidden);
      hide();
    };
  }, []);

  async function save(event: React.FormEvent) {
    event.preventDefault();
    const problem = validateBalance(input);
    setMessage(problem ?? "");
    if (problem) return;
    await run(async () => {
      try {
        await request("/api/balance", "PUT", { balance: input });
        setEditing(false);
        setInput("");
        reload();
      } catch (failure) {
        const reason = failure instanceof ApiError ? failure.errors.balance : undefined;
        setMessage(reason ?? "保存できませんでした");
      }
    });
  }

  if (error) return <p className="error">{error}</p>;
  if (!data) return null;

  return (
    <section className="panel balance">
      現在の残高
      {data.balance === null ? (
        <p>未設定です。今の残高を設定してください。</p>
      ) : revealed ? (
        <strong>{formatYen(data.balance)}</strong>
      ) : (
        // 隠している間は、本当の金額を画面に書き出さない
        <strong className="mosaic" aria-label="残高は隠されています">
          888,888円
        </strong>
      )}
      {editing ? (
        <form onSubmit={save} noValidate>
          <label>
            今の残高（円）
            <input
              type={revealed ? "text" : "password"}
              inputMode="numeric"
              autoComplete="off"
              value={input}
              onChange={(e) => setInput(e.target.value)}
              autoFocus
            />
          </label>
          {message && <p className="error">{message}</p>}
          <button type="submit" className="primary" disabled={sending}>
            保存
          </button>
          <button
            type="button"
            onClick={() => {
              setEditing(false);
              setInput("");
            }}
          >
            中止
          </button>
        </form>
      ) : (
        <div className="filters">
          {data.configured && (
            <button type="button" onClick={() => setRevealed(!revealed)}>
              {revealed ? "隠す" : "表示"}
            </button>
          )}
          <button
            type="button"
            onClick={() => {
              setEditing(true);
              setMessage("");
            }}
          >
            {data.configured ? "残高を直す" : "残高を設定"}
          </button>
        </div>
      )}
    </section>
  );
}

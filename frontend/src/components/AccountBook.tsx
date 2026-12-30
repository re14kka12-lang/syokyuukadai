"use client";

import { useCallback, useEffect, useState } from "react";
import { AccountCard, type Send } from "./AccountCard";
import type { Account } from "@/lib/account";
import { ApiError, request } from "@/lib/api";
import type { FieldErrors } from "@/lib/types";
import { useSubmit } from "@/lib/useSubmit";
import { validateAccount } from "@/lib/validate";

// 操作がないまま、この時間が過ぎたらロックする
const IDLE_LIMIT = 3 * 60 * 1000;

/** ロックを解除した後の画面。onLock でパスコードの入力に戻る */
export function AccountBook({ token, onLock }: { token: string; onLock: () => void }) {
  const [accounts, setAccounts] = useState<Account[]>();
  const [version, setVersion] = useState(0);
  const [revealed, setRevealed] = useState(false);
  const [name, setName] = useState("");
  const [opening, setOpening] = useState("");
  const [errors, setErrors] = useState<FieldErrors>({});
  const [message, setMessage] = useState("");

  const { sending, run } = useSubmit();

  const fail = useCallback(
    (error: unknown, fallback: string) => {
      if (error instanceof ApiError && error.status === 401) onLock();
      else if (error instanceof ApiError && error.status === 404) {
        setMessage("データが見つかりません");
      } else setMessage(fallback);
    },
    [onLock],
  );

  useEffect(() => {
    let active = true;
    request<Account[]>("/api/accounts", "GET", undefined, token).then(
      (data) => active && setAccounts(data),
      (error) => active && fail(error, "読み込めませんでした"),
    );
    return () => {
      active = false;
    };
  }, [token, version, fail]);

  // 別のタブに移ったときと、しばらく操作がないときはロックする
  useEffect(() => {
    let timer = window.setTimeout(onLock, IDLE_LIMIT);
    const restart = () => {
      window.clearTimeout(timer);
      timer = window.setTimeout(onLock, IDLE_LIMIT);
    };
    const hidden = () => document.hidden && onLock();
    window.addEventListener("pointerdown", restart);
    window.addEventListener("keydown", restart);
    document.addEventListener("visibilitychange", hidden);
    return () => {
      window.clearTimeout(timer);
      window.removeEventListener("pointerdown", restart);
      window.removeEventListener("keydown", restart);
      document.removeEventListener("visibilitychange", hidden);
    };
  }, [onLock]);

  const send: Send = async (path, method, body, onError) => {
    setMessage("");
    try {
      await request(path, method, body, token);
      setVersion((value) => value + 1);
      return true;
    } catch (error) {
      if (error instanceof ApiError && error.status === 400) onError(error.errors);
      else fail(error, "保存できませんでした");
      return false;
    }
  };

  async function addAccount(event: React.FormEvent) {
    event.preventDefault();
    const body = { name, openingBalance: opening || "0" };
    const found = validateAccount(body);
    setErrors(found);
    if (Object.keys(found).length > 0) return;
    await run(async () => {
      if (await send("/api/accounts", "POST", body, setErrors)) {
        setName("");
        setOpening("");
      }
    });
  }

  return (
    <div className={revealed ? undefined : "masked"}>
      <div className="filters">
        <button type="button" aria-pressed={revealed} onClick={() => setRevealed(!revealed)}>
          {revealed ? "モザイクをかける" : "金額と名前を表示"}
        </button>
        <button type="button" onClick={onLock}>
          ロックする
        </button>
      </div>
      {message && <p className="error">{message}</p>}
      {accounts?.length === 0 && <p>口座はまだありません。下の欄から追加してください。</p>}
      {accounts?.map((account) => (
        <AccountCard key={account.id} account={account} revealed={revealed} send={send} />
      ))}

      <form onSubmit={addAccount} noValidate className="panel">
        <strong>口座を追加</strong>
        <label>
          口座名
          <input value={name} onChange={(e) => setName(e.target.value)} autoComplete="off" />
        </label>
        {errors.name && <p className="error">{errors.name}</p>}
        <label>
          今の残高（円）
          <input inputMode="numeric" value={opening} onChange={(e) => setOpening(e.target.value)} />
        </label>
        {errors.openingBalance && <p className="error">{errors.openingBalance}</p>}
        <button type="submit" className="primary" disabled={sending}>
          追加
        </button>
      </form>
    </div>
  );
}

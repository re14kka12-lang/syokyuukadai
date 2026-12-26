"use client";

import { useCallback, useEffect, useState } from "react";
import { AccountBook } from "@/components/AccountBook";
import { BottomNav } from "@/components/BottomNav";
import { PasscodeForm } from "@/components/PasscodeForm";
import { useApi } from "@/lib/api";

export default function AccountsPage() {
  const status = useApi<{ configured: boolean }>("/api/lock");
  // トークンは画面の中だけに持つ。ほかの画面に移るか再読み込みすると、またロックされる
  const [token, setToken] = useState("");
  const { reload } = status;
  const lock = useCallback(() => {
    setToken("");
    reload();
  }, [reload]);

  // Next.js は別の画面に移っても状態を残すことがあるため、離れるときに必ずトークンを捨てる
  useEffect(() => () => setToken(""), []);

  return (
    <>
      <header className="title">
        <h1>口座</h1>
      </header>
      {status.error && <p className="error">{status.error}</p>}
      {token ? (
        <AccountBook token={token} onLock={lock} />
      ) : (
        status.data && <PasscodeForm configured={status.data.configured} onUnlock={setToken} />
      )}
      <BottomNav />
    </>
  );
}

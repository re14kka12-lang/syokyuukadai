"use client";

import { useState } from "react";
import { EmailForms } from "./EmailForms";
import { WithdrawForm } from "./WithdrawForm";
import { ApiError, request } from "@/lib/api";
import type { Me } from "@/lib/types";

/** 登録したアドレスを確認するまで表示する画面 */
export function VerifyEmail({ me, onChange }: { me: Me; onChange: () => void }) {
  const [code, setCode] = useState("");
  const [message, setMessage] = useState("");

  async function run(action: () => Promise<unknown>, success: string) {
    setMessage("");
    try {
      await action();
      setMessage(success);
      onChange();
    } catch (error) {
      const failure = error instanceof ApiError ? error : undefined;
      const first = failure && Object.values(failure.errors)[0];
      setMessage(first ?? (failure?.reason || "処理できませんでした"));
    }
  }

  async function logout() {
    await run(() => request("/api/logout", "POST"), "");
    // eslint-disable-next-line @next/next/no-location-assign-relative-destination
    window.location.assign("/");
  }

  return (
    <>
      <header className="title">
        <h1>メールアドレスの確認</h1>
      </header>
      <p>{me.pendingEmail ?? me.email} に届いた6桁の確認コードを入力してください。</p>
      <form
        noValidate
        onSubmit={(event) => {
          event.preventDefault();
          run(() => request("/api/email/verify", "POST", { code }), "");
        }}
      >
        <label>
          確認コード
          <input
            inputMode="numeric"
            autoComplete="one-time-code"
            value={code}
            onChange={(e) => setCode(e.target.value)}
          />
        </label>
        {message && <p className="error">{message}</p>}
        <button type="submit" className="primary">
          確認する
        </button>
        <button
          type="button"
          onClick={() => run(() => request("/api/email/resend", "POST"), "コードを送り直しました")}
        >
          コードを送り直す
        </button>
        <button type="button" onClick={logout}>
          ログアウト
        </button>
      </form>
      <p>アドレスを間違えた場合は、ここから直せます。</p>
      <EmailForms me={{ ...me, pendingEmail: null }} onChange={onChange} />
      <WithdrawForm />
    </>
  );
}

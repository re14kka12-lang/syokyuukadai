"use client";

import { useCallback, useEffect, useState } from "react";
import { RecoveryCode } from "./RecoveryCode";
import { VerifyEmail } from "./VerifyEmail";
import { ApiError, LOGIN_REQUIRED, request } from "@/lib/api";
import type { Me } from "@/lib/types";

type Mode = "login" | "signup" | "reset";

const TITLES: Record<Mode, string> = {
  login: "ログイン",
  signup: "アカウントを作成",
  reset: "パスワードの再設定",
};

/** ログインするまで、中の画面を表示しない */
export function AuthGate({ children }: { children: React.ReactNode }) {
  const [state, setState] = useState<"loading" | "out" | "in" | "error">("loading");
  const [me, setMe] = useState<Me>();
  const [recoveryCode, setRecoveryCode] = useState("");

  const check = useCallback(() => {
    request<Me>("/api/me").then(
      (data) => {
        setMe(data);
        setState("in");
      },
      (error) => setState(error instanceof ApiError && error.status === 401 ? "out" : "error"),
    );
  }, []);

  useEffect(() => {
    check();
    const expired = () => setState("out");
    window.addEventListener(LOGIN_REQUIRED, expired);
    return () => window.removeEventListener(LOGIN_REQUIRED, expired);
  }, [check]);

  if (state === "loading") return null;
  if (state === "error") return <p className="error">サーバーに接続できません</p>;
  if (recoveryCode) {
    return <RecoveryCode code={recoveryCode} onClose={() => setRecoveryCode("")} />;
  }
  if (state === "in" && me) {
    return me.verified ? children : <VerifyEmail me={me} onChange={check} />;
  }

  return (
    <AuthForm
      onDone={(code) => {
        setRecoveryCode(code ?? "");
        setState("loading");
        check();
      }}
    />
  );
}

function AuthForm({ onDone }: { onDone: (recoveryCode?: string) => void }) {
  const [mode, setMode] = useState<Mode>("login");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [confirm, setConfirm] = useState("");
  const [code, setCode] = useState("");
  const [message, setMessage] = useState("");
  const [sending, setSending] = useState(false);

  function change(next: Mode) {
    setMode(next);
    setPassword("");
    setConfirm("");
    setMessage("");
  }

  async function submit(event: React.FormEvent) {
    event.preventDefault();
    if (mode !== "login" && password !== confirm) {
      setMessage("確認用のパスワードが一致しません");
      return;
    }
    setSending(true);
    setMessage("");
    const path = { login: "/api/login", signup: "/api/signup", reset: "/api/password_reset" }[mode];
    try {
      const body = { email, password, recoveryCode: mode === "reset" ? code : undefined };
      const result = await request<{ recoveryCode?: string }>(path, "POST", body);
      onDone(result.recoveryCode);
    } catch (error) {
      const failure = error instanceof ApiError ? error : undefined;
      const first = failure && Object.values(failure.errors)[0];
      setMessage(first ?? (failure?.reason || "処理できませんでした"));
      setSending(false);
    }
  }

  return (
    <form onSubmit={submit} noValidate>
      <header className="title">
        <h1>{TITLES[mode]}</h1>
      </header>
      {mode === "signup" && <p>招待されたメールアドレスだけ登録できます。</p>}
      <label>
        メールアドレス
        <input
          type="email"
          value={email}
          onChange={(e) => setEmail(e.target.value)}
          autoComplete="username"
        />
      </label>
      {mode === "reset" && (
        <label>
          復旧コード
          <input value={code} onChange={(e) => setCode(e.target.value)} autoComplete="off" />
        </label>
      )}
      <label>
        {mode === "reset" ? "新しいパスワード" : "パスワード"}
        <input
          type="password"
          value={password}
          onChange={(e) => setPassword(e.target.value)}
          autoComplete={mode === "login" ? "current-password" : "new-password"}
        />
      </label>
      {mode !== "login" && (
        <>
          <label>
            パスワード（確認）
            <input
              type="password"
              value={confirm}
              onChange={(e) => setConfirm(e.target.value)}
              autoComplete="new-password"
            />
          </label>
          <p>10文字以上で、英字と数字の両方を使ってください。</p>
        </>
      )}
      {message && <p className="error">{message}</p>}
      <button type="submit" className="primary" disabled={sending}>
        {mode === "login" ? "ログイン" : mode === "signup" ? "作成する" : "再設定する"}
      </button>
      {mode !== "login" && (
        <button type="button" onClick={() => change("login")}>
          ログインに戻る
        </button>
      )}
      {mode === "login" && (
        <>
          <button type="button" onClick={() => change("signup")}>
            アカウントを作成
          </button>
          <button type="button" onClick={() => change("reset")}>
            パスワードを忘れた
          </button>
        </>
      )}
    </form>
  );
}

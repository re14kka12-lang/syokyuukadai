"use client";

import { useState } from "react";
import { BackupPanel } from "@/components/BackupPanel";
import { BottomNav } from "@/components/BottomNav";
import { RecoveryCode } from "@/components/RecoveryCode";
import { SecretForm } from "@/components/SecretForm";
import { WithdrawForm } from "@/components/WithdrawForm";
import { request, useApi } from "@/lib/api";
import type { Me } from "@/lib/types";
import { validatePasscode, validatePassword } from "@/lib/validate";

export default function SettingsPage() {
  const me = useApi<Me>("/api/me");
  const lock = useApi<{ configured: boolean }>("/api/lock");
  const [recoveryCode, setRecoveryCode] = useState("");
  const [message, setMessage] = useState("");

  async function logout() {
    try {
      await request("/api/logout", "POST");
      // 画面に残った前の利用者の内容を消すため、読み込み直す
      // eslint-disable-next-line @next/next/no-location-assign-relative-destination
      window.location.assign("/");
    } catch {
      setMessage("ログアウトできませんでした");
    }
  }

  return (
    <>
      <header className="title">
        <h1>設定</h1>
      </header>
      {me.data && <p>{me.data.username} でログイン中</p>}
      {message && <p className="error">{message}</p>}
      <button type="button" onClick={logout}>
        ログアウト
      </button>

      <SecretForm
        title="パスワードの変更"
        fields={[
          { name: "currentPassword", label: "今のパスワード" },
          { name: "password", label: "新しいパスワード", confirm: true, check: validatePassword },
        ]}
        send={(values) => request("/api/me/password", "PUT", values)}
      />

      {lock.data?.configured && (
        <>
          <SecretForm
            title="パスコードの変更"
            fields={[
              { name: "currentPasscode", label: "今のパスコード" },
              {
                name: "passcode",
                label: "新しいパスコード",
                confirm: true,
                check: validatePasscode,
              },
            ]}
            send={(values) => request("/api/lock", "PUT", values)}
          />
          <SecretForm
            title="パスコードを忘れた"
            fields={[
              { name: "currentPassword", label: "ログインのパスワード" },
              {
                name: "passcode",
                label: "新しいパスコード",
                confirm: true,
                check: validatePasscode,
              },
            ]}
            send={(values) => request("/api/lock/reset", "POST", values)}
          />
        </>
      )}

      {recoveryCode ? (
        <RecoveryCode code={recoveryCode} onClose={() => setRecoveryCode("")} />
      ) : (
        <SecretForm
          title="復旧コードを作り直す"
          fields={[{ name: "currentPassword", label: "今のパスワード" }]}
          send={async (values) => {
            const result = await request<{ recoveryCode: string }>(
              "/api/me/recovery_code",
              "POST",
              values,
            );
            setRecoveryCode(result.recoveryCode);
          }}
        />
      )}

      {lock.data && <BackupPanel needsPasscode={lock.data.configured} />}
      <WithdrawForm />
      <BottomNav />
    </>
  );
}

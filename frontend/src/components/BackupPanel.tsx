"use client";

import { useState } from "react";
import { ApiError, request } from "@/lib/api";
import { validateRequired } from "@/lib/validate";

/** 記録をファイルに書き出し、ファイルから戻す */
export function BackupPanel({ needsPasscode }: { needsPasscode: boolean }) {
  const [password, setPassword] = useState("");
  const [passcode, setPasscode] = useState("");
  const [file, setFile] = useState<File | null>(null);
  const [message, setMessage] = useState("");
  const [sending, setSending] = useState(false);
  const secrets = { currentPassword: password, passcode };

  const missing = () =>
    validateRequired(password, "ログインのパスワード") ??
    (needsPasscode ? validateRequired(passcode, "口座のパスコード") : undefined);

  async function run(action: () => Promise<string>) {
    const problem = missing();
    if (problem) return setMessage(problem);
    setSending(true);
    setMessage("");
    try {
      setMessage(await action());
      setPassword("");
      setPasscode("");
    } catch (error) {
      const failure = error instanceof ApiError ? error : undefined;
      const first = failure && Object.values(failure.errors)[0];
      setMessage(first ?? (failure?.reason || "処理できませんでした"));
    }
    setSending(false);
  }

  const download = () =>
    run(async () => {
      const data = await request<{ exportedAt: string }>("/api/backup/export", "POST", secrets);
      const url = URL.createObjectURL(
        new Blob([JSON.stringify(data)], { type: "application/json" }),
      );
      const link = document.createElement("a");
      link.href = url;
      link.download = `kakeibo-backup-${data.exportedAt.slice(0, 10)}.json`;
      link.click();
      URL.revokeObjectURL(url);
      return "書き出しました";
    });

  const restore = () => {
    if (!file) return setMessage("バックアップのファイルを選んでください");
    const problem = missing();
    if (problem) return setMessage(problem);
    if (!window.confirm("今の記録をすべて消して、ファイルの内容に置き換えます。よろしいですか？")) {
      return;
    }
    run(async () => {
      let backup: unknown;
      try {
        backup = JSON.parse(await file.text());
      } catch {
        return "ファイルを読み取れません";
      }
      await request("/api/backup/restore", "POST", { ...secrets, backup });
      return "元に戻しました";
    });
  };

  return (
    <details className="panel">
      <summary>バックアップ</summary>
      <p>
        書き出したファイルは暗号化されていません。口座の内容も含むため、安全な場所に保管してください。
      </p>
      <form onSubmit={(event) => event.preventDefault()}>
        <label>
          ログインのパスワード
          <input
            type="password"
            autoComplete="off"
            value={password}
            onChange={(e) => setPassword(e.target.value)}
          />
        </label>
        {needsPasscode && (
          <label>
            口座のパスコード
            <input
              type="password"
              autoComplete="off"
              value={passcode}
              onChange={(e) => setPasscode(e.target.value)}
            />
          </label>
        )}
        <button type="button" className="primary" onClick={download} disabled={sending}>
          ファイルに書き出す
        </button>
        <label>
          戻すファイル
          <input
            type="file"
            accept="application/json,.json"
            onChange={(e) => setFile(e.target.files?.[0] ?? null)}
          />
        </label>
        <button type="button" className="danger" onClick={restore} disabled={sending}>
          ファイルから戻す
        </button>
        {message && <p>{message}</p>}
      </form>
    </details>
  );
}

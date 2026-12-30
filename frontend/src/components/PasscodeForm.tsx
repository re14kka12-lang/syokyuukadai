"use client";

import { useState } from "react";
import { ApiError, request } from "@/lib/api";
import { useSubmit } from "@/lib/useSubmit";
import { validatePasscode, validateRequired } from "@/lib/validate";

/** 初回はパスコードを決め、2回目からは入力して開く */
export function PasscodeForm({
  configured,
  onUnlock,
}: {
  configured: boolean;
  onUnlock: (token: string) => void;
}) {
  const [passcode, setPasscode] = useState("");
  const [confirm, setConfirm] = useState("");
  const [message, setMessage] = useState("");
  const { sending, run } = useSubmit();

  async function submit(event: React.FormEvent) {
    event.preventDefault();
    const problem = configured
      ? validateRequired(passcode, "パスコード")
      : validatePasscode(passcode);
    if (problem) {
      setMessage(problem);
      return;
    }
    if (!configured && passcode !== confirm) {
      setMessage("確認用のパスコードが一致しません");
      return;
    }
    await run(async () => {
      try {
        const path = configured ? "/api/unlock" : "/api/lock";
        const { token } = await request<{ token: string }>(path, "POST", { passcode });
        onUnlock(token);
      } catch (error) {
        const failure = error instanceof ApiError ? error : undefined;
        setMessage(failure?.errors.passcode ?? (failure?.reason || "開けませんでした"));
        setPasscode("");
        setConfirm("");
      }
    });
  }

  return (
    <form onSubmit={submit} noValidate>
      <p>
        {configured
          ? "パスコードを入力してください。"
          : "口座画面を守るパスコードを決めてください（8文字以上。英字と数字の両方）。"}
      </p>
      <label>
        パスコード
        <input
          type="password"
          value={passcode}
          onChange={(e) => setPasscode(e.target.value)}
          autoComplete="off"
        />
      </label>
      {!configured && (
        <label>
          パスコード（確認）
          <input
            type="password"
            value={confirm}
            onChange={(e) => setConfirm(e.target.value)}
            autoComplete="off"
          />
        </label>
      )}
      {configured && <p>忘れた場合は「設定」の画面で再設定できます。</p>}
      {message && <p className="error">{message}</p>}
      <button type="submit" className="primary" disabled={sending}>
        {configured ? "開く" : "設定して開く"}
      </button>
    </form>
  );
}

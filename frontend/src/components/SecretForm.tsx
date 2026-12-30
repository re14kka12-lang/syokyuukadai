"use client";

import { useState } from "react";
import { ApiError } from "@/lib/api";
import { useSubmit } from "@/lib/useSubmit";

type Field = { name: string; label: string; confirm?: boolean };

/** パスワードなどを入力して送る、折りたたみ式のフォーム。send が false を返すと中止とみなす */
export function SecretForm({
  title,
  fields,
  send,
}: {
  title: string;
  fields: Field[];
  send: (values: Record<string, string>) => Promise<unknown>;
}) {
  const [values, setValues] = useState<Record<string, string>>({});
  const [message, setMessage] = useState("");
  const [done, setDone] = useState(false);
  const { sending, run } = useSubmit();
  const inputs = fields.flatMap((field) =>
    field.confirm
      ? [field, { name: `${field.name}Confirm`, label: `${field.label}（確認）` }]
      : [field],
  );

  async function submit(event: React.FormEvent) {
    event.preventDefault();
    setDone(false);
    setMessage("");
    if (fields.some((f) => f.confirm && values[f.name] !== values[`${f.name}Confirm`])) {
      setMessage("確認用の入力が一致しません");
      return;
    }
    const body = Object.fromEntries(fields.map((f) => [f.name, values[f.name] ?? ""]));
    await run(async () => {
      try {
        if ((await send(body)) === false) return;
        setValues({});
        setDone(true);
      } catch (error) {
        const failure = error instanceof ApiError ? error : undefined;
        const first = failure && Object.values(failure.errors)[0];
        setMessage(first ?? (failure?.reason || "処理できませんでした"));
      }
    });
  }

  return (
    <details className="panel">
      <summary>{title}</summary>
      <form onSubmit={submit} noValidate>
        {inputs.map((field) => (
          <label key={field.name}>
            {field.label}
            <input
              type="password"
              autoComplete="off"
              value={values[field.name] ?? ""}
              onChange={(e) => setValues({ ...values, [field.name]: e.target.value })}
            />
          </label>
        ))}
        {message && <p className="error">{message}</p>}
        {done && <p>完了しました</p>}
        <button type="submit" className="primary" disabled={sending}>
          実行
        </button>
      </form>
    </details>
  );
}

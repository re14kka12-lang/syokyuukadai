"use client";

import { useState } from "react";
import { BalanceChart } from "./BalanceChart";
import { type Account, type AccountEntry, withBalance } from "@/lib/account";
import { formatYen, signedYen } from "@/lib/format";
import type { FieldErrors } from "@/lib/types";
import { useToday } from "@/lib/useClientDate";
import { useSubmit } from "@/lib/useSubmit";
import { DATE_MAX, DATE_MIN, validateAccount, validateAccountEntry } from "@/lib/validate";

/** 書き込みを実行する。成功したら true、入力の不備は onError に渡す */
export type Send = (
  path: string,
  method: string,
  body: unknown,
  onError: (errors: FieldErrors) => void,
) => Promise<boolean>;

const entryType = (entry: AccountEntry) => (entry.direction === "in" ? "income" : "expense");

function EntryForm({
  accountId,
  entry,
  send,
  onDone,
}: {
  accountId: number;
  entry?: AccountEntry;
  send: Send;
  onDone: () => void;
}) {
  const today = useToday();
  const [direction, setDirection] = useState<AccountEntry["direction"]>(entry?.direction ?? "out");
  const [date, setDate] = useState(entry?.date ?? today);
  const [amount, setAmount] = useState(entry ? String(entry.amount) : "");
  const [memo, setMemo] = useState(entry?.memo ?? "");
  const [errors, setErrors] = useState<FieldErrors>({});
  const base = `/api/accounts/${accountId}/entries`;
  const { sending, run } = useSubmit();

  async function submit(event: React.FormEvent) {
    event.preventDefault();
    const found = validateAccountEntry({ date, amount, memo });
    setErrors(found);
    if (Object.keys(found).length > 0) return;
    const body = { date, direction, amount, memo };
    const path = entry ? `${base}/${entry.id}` : base;
    await run(async () => {
      if (await send(path, entry ? "PUT" : "POST", body, setErrors)) onDone();
    });
  }

  async function remove() {
    if (!window.confirm("この明細を削除しますか？")) return;
    await run(async () => {
      if (await send(`${base}/${entry?.id}`, "DELETE", undefined, setErrors)) onDone();
    });
  }

  return (
    <form onSubmit={submit} noValidate className="panel">
      <div className="toggle">
        {(["out", "in"] as const).map((value) => (
          <button
            key={value}
            type="button"
            aria-pressed={direction === value}
            onClick={() => setDirection(value)}
          >
            {value === "out" ? "出金・引き落とし" : "入金"}
          </button>
        ))}
      </div>
      <label>
        日付（先の日付は予定になります）
        <input
          type="date"
          min={DATE_MIN}
          max={DATE_MAX}
          value={date}
          onChange={(e) => setDate(e.target.value)}
        />
      </label>
      {errors.date && <p className="error">{errors.date}</p>}
      <label>
        金額（円）
        <input inputMode="numeric" value={amount} onChange={(e) => setAmount(e.target.value)} />
      </label>
      {errors.amount && <p className="error">{errors.amount}</p>}
      <label>
        内容
        <input
          value={memo}
          onChange={(e) => setMemo(e.target.value)}
          placeholder="家賃、給料など"
        />
      </label>
      {errors.memo && <p className="error">{errors.memo}</p>}
      <button type="submit" className="primary" disabled={sending}>
        保存
      </button>
      {entry && (
        <button type="button" className="danger" onClick={remove} disabled={sending}>
          削除
        </button>
      )}
      <button type="button" onClick={onDone}>
        中止
      </button>
    </form>
  );
}

/** 口座名と、最初の残高を直す */
function AccountForm({
  account,
  send,
  onDone,
}: {
  account: Account;
  send: Send;
  onDone: () => void;
}) {
  const [name, setName] = useState(account.name);
  const [opening, setOpening] = useState(String(account.openingBalance));
  const [errors, setErrors] = useState<FieldErrors>({});
  const { sending, run } = useSubmit();

  async function submit(event: React.FormEvent) {
    event.preventDefault();
    const body = { name, openingBalance: opening };
    const found = validateAccount(body);
    setErrors(found);
    if (Object.keys(found).length > 0) return;
    await run(async () => {
      if (await send(`/api/accounts/${account.id}`, "PUT", body, setErrors)) onDone();
    });
  }

  return (
    <form onSubmit={submit} noValidate className="panel">
      <strong>口座を編集</strong>
      <label>
        口座名
        <input value={name} onChange={(e) => setName(e.target.value)} autoComplete="off" />
      </label>
      {errors.name && <p className="error">{errors.name}</p>}
      <label>
        最初の残高（円）
        <input inputMode="numeric" value={opening} onChange={(e) => setOpening(e.target.value)} />
      </label>
      {errors.openingBalance && <p className="error">{errors.openingBalance}</p>}
      <p>最初の残高は、明細を足す前の金額です。直すと現在の残高も変わります。</p>
      <button type="submit" className="primary" disabled={sending}>
        保存
      </button>
      <button type="button" onClick={onDone}>
        中止
      </button>
    </form>
  );
}

export function AccountCard({
  account,
  revealed,
  send,
}: {
  account: Account;
  revealed: boolean;
  send: Send;
}) {
  // "new" は追加中、数値は編集中の明細
  const [editing, setEditing] = useState<"new" | number | null>(null);
  const [editingAccount, setEditingAccount] = useState(false);
  const rows = withBalance(account.openingBalance, account.entries);
  const done = rows.filter((row) => !row.scheduled);
  const scheduled = rows.filter((row) => row.scheduled);
  const { sending, run } = useSubmit();

  async function removeAccount() {
    if (!window.confirm("この口座と明細をすべて削除しますか？")) return;
    await run(() => send(`/api/accounts/${account.id}`, "DELETE", undefined, () => {}));
  }

  const list = (items: typeof rows) => (
    <ul className="rows">
      {items.map((item) =>
        editing === item.id && revealed ? (
          <li key={item.id}>
            <EntryForm
              accountId={account.id}
              entry={item}
              send={send}
              onDone={() => setEditing(null)}
            />
          </li>
        ) : (
          <li key={item.id} className="row">
            <span>{item.date.replaceAll("-", "/")}</span>
            <span className="grow memo secret">{item.memo}</span>
            <span className="amounts secret">
              <span className={entryType(item)}>{signedYen(entryType(item), item.amount)}</span>
              <small>残高 {formatYen(item.balance)}</small>
            </span>
            {revealed && (
              <button type="button" onClick={() => setEditing(item.id)}>
                編集
              </button>
            )}
          </li>
        ),
      )}
    </ul>
  );

  return (
    <section className="account">
      <h2 className="secret">{account.name}</h2>
      {revealed &&
        (editingAccount ? (
          <AccountForm account={account} send={send} onDone={() => setEditingAccount(false)} />
        ) : (
          <button type="button" onClick={() => setEditingAccount(true)}>
            口座を編集
          </button>
        ))}
      <p className="balance">
        現在の残高 <strong className="secret">{formatYen(account.balance)}</strong>
      </p>
      <dl className="totals">
        <dt>引き落とし予定</dt>
        <dd className="expense secret">{signedYen("expense", account.scheduledOut)}</dd>
        <dt>入金予定</dt>
        <dd className="income secret">{signedYen("income", account.scheduledIn)}</dd>
        <dt>予定を反映した残高</dt>
        <dd className={account.projected < 0 ? "expense secret" : "secret"}>
          {formatYen(account.projected)}
        </dd>
      </dl>
      {account.projected < 0 && <p className="error">予定どおりだと残高が足りなくなります</p>}
      {rows.length > 0 && (
        <BalanceChart
          balances={[account.openingBalance, ...rows.map((row) => row.balance)]}
          scheduledFrom={done.length + 1}
        />
      )}

      {editing === "new" ? (
        <EntryForm accountId={account.id} send={send} onDone={() => setEditing(null)} />
      ) : (
        <button type="button" onClick={() => setEditing("new")}>
          ＋ 入金・出金を追加
        </button>
      )}

      {scheduled.length > 0 && (
        <>
          <h3>これからの予定</h3>
          {list(scheduled)}
        </>
      )}
      <h3>これまでの入出金</h3>
      {done.length === 0 ? <p>記録はありません</p> : list([...done].reverse())}
      {revealed && (
        <button type="button" className="danger" onClick={removeAccount} disabled={sending}>
          この口座を削除
        </button>
      )}
    </section>
  );
}

"use client";

import { SecretForm } from "./SecretForm";
import { request } from "@/lib/api";
import type { Me } from "@/lib/types";

/** メールアドレスの変更。新しいアドレスに届くコードを入力すると置き換わる */
export function EmailForms({ me, onChange }: { me: Me; onChange: () => void }) {
  return (
    <>
      <SecretForm
        title="メールアドレスの変更"
        fields={[
          { name: "email", label: "新しいメールアドレス", type: "email" },
          { name: "currentPassword", label: "今のパスワード" },
        ]}
        send={async (values) => {
          await request("/api/me/email", "POST", values);
          onChange();
        }}
      />
      {me.pendingEmail && (
        <section className="panel">
          <p>{me.pendingEmail} に確認コードを送りました。</p>
          <SecretForm
            title="確認コードを入力する"
            fields={[{ name: "code", label: "確認コード（6桁）", type: "text" }]}
            send={async (values) => {
              await request("/api/email/verify", "POST", values);
              onChange();
            }}
          />
        </section>
      )}
    </>
  );
}

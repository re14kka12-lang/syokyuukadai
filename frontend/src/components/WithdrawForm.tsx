"use client";

import { SecretForm } from "./SecretForm";
import { request } from "@/lib/api";

/** 退会。アカウントと記録をすべて消す */
export function WithdrawForm() {
  return (
    <>
      <SecretForm
        title="退会する"
        fields={[{ name: "currentPassword", label: "今のパスワード" }]}
        send={async (values) => {
          const message =
            "アカウントとすべての記録を削除します。元に戻せません。退会しますか？\n（サーバーのバックアップに残る分は、保存期間が過ぎると消えます）";
          if (!window.confirm(message)) return false;
          await request("/api/me/withdraw", "POST", values);
          // eslint-disable-next-line @next/next/no-location-assign-relative-destination
          window.location.assign("/");
        }}
      />
    </>
  );
}

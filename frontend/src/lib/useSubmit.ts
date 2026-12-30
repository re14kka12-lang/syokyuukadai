"use client";

import { useRef, useState } from "react";

/** 送信中は、次の送信を受け付けない。ボタンは sending で無効にする */
export function useSubmit() {
  const busy = useRef(false);
  const [sending, setSending] = useState(false);

  async function run(action: () => Promise<unknown>) {
    // 連打は再描画より早く届くことがあるため、状態ではなく ref で判定する
    if (busy.current) return;
    busy.current = true;
    setSending(true);
    try {
      await action();
    } finally {
      busy.current = false;
      setSending(false);
    }
  }

  return { sending, run };
}

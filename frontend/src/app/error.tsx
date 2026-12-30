"use client";

import { useEffect } from "react";

/** 画面の表示中に思わぬ失敗が起きた場合 */
export default function ErrorPage({ error, retry }: { error: unknown; retry: () => void }) {
  useEffect(() => {
    console.error(error);
  }, [error]);

  return (
    <>
      <p className="error">画面を表示できませんでした</p>
      <button type="button" className="primary" onClick={() => retry()}>
        もう一度表示する
      </button>
    </>
  );
}

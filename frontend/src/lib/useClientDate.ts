"use client";

import { useSyncExternalStore } from "react";
import { toDateText } from "./format";

const subscribe = () => () => {};

/** 今日の日付。サーバー側の描画では空文字にして、表示の食い違いを防ぐ */
export const useToday = () =>
  useSyncExternalStore(
    subscribe,
    () => toDateText(new Date()),
    () => "",
  );

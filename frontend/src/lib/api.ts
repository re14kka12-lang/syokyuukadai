"use client";

import { useCallback, useEffect, useState } from "react";
import type { FieldErrors } from "./types";

/** ログインが切れたときに window へ送るイベント */
export const LOGIN_REQUIRED = "login-required";

export class ApiError extends Error {
  constructor(
    public status: number,
    public errors: FieldErrors = {},
    public reason = "",
  ) {
    super(`API error ${status}`);
  }
}

export async function request<T>(
  path: string,
  method = "GET",
  body?: unknown,
  token?: string,
): Promise<T> {
  const headers: Record<string, string> = {};
  // 書き込みは JSON だけを受け付けるため、常に指定する
  if (method !== "GET") headers["Content-Type"] = "application/json";
  if (token) headers.Authorization = `Bearer ${token}`;

  const response = await fetch(path, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body),
    cache: "no-store",
  });
  if (!response.ok) {
    const data = await response.json().catch(() => ({}));
    if (data.code === "login_required") window.dispatchEvent(new Event(LOGIN_REQUIRED));
    throw new ApiError(response.status, data.errors, data.message);
  }
  return (response.status === 204 ? undefined : await response.json()) as T;
}

export const loadErrorMessage = (error: unknown) =>
  error instanceof ApiError && error.status === 404
    ? "データが見つかりません"
    : "読み込めませんでした";

type Result<T> = { key: string; scope?: string; data?: T; error?: string };

/**
 * path が null の間は読み込まない。
 * scope を指定すると、同じ scope の間は、次の結果が届くまで前の結果を返す(続きの読み込み用)
 */
export function useApi<T>(path: string | null, scope?: string) {
  const [version, setVersion] = useState(0);
  const [result, setResult] = useState<Result<T>>({ key: "" });

  useEffect(() => {
    if (!path) return;
    // 条件が変わった後に届いた古い応答は捨てる
    let active = true;
    request<T>(path).then(
      (data) => active && setResult({ key: path, scope, data }),
      (error) => active && setResult({ key: path, scope, error: loadErrorMessage(error) }),
    );
    return () => {
      active = false;
    };
  }, [path, scope, version]);

  const current =
    result.key === path || (scope !== undefined && result.scope === scope) ? result : undefined;
  const reload = useCallback(() => setVersion((value) => value + 1), []);

  return { data: current?.data, error: current?.error, reload };
}

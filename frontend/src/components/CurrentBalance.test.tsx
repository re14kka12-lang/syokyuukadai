// @vitest-environment jsdom
import { cleanup, fireEvent, render, screen } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { CurrentBalance } from "./CurrentBalance";

const fetchMock = vi.fn(async () => Response.json({ configured: true, balance: 12345 }));

beforeEach(() => vi.stubGlobal("fetch", fetchMock));
afterEach(() => {
  cleanup();
  vi.unstubAllGlobals();
  fetchMock.mockClear();
});

describe("現在の残高", () => {
  it("「表示」を押すまで、金額を画面に書き出さない", async () => {
    render(<CurrentBalance />);

    const show = await screen.findByText("表示");
    expect(document.body.textContent).not.toContain("12,345");
    fireEvent.click(show);
    expect(screen.getByText("12,345円")).toBeDefined();
  });

  it("入力を中止すると、途中の値は残らない", async () => {
    render(<CurrentBalance />);

    fireEvent.click(await screen.findByText("残高を直す"));
    fireEvent.change(screen.getByLabelText("今の残高（円）"), { target: { value: "500" } });
    fireEvent.click(screen.getByText("中止"));
    fireEvent.click(screen.getByText("残高を直す"));
    expect(screen.getByLabelText<HTMLInputElement>("今の残高（円）").value).toBe("");
  });

  it("不正な値は送らない", async () => {
    render(<CurrentBalance />);

    fireEvent.click(await screen.findByText("残高を直す"));
    fireEvent.change(screen.getByLabelText("今の残高（円）"), { target: { value: "-1" } });
    fireEvent.click(screen.getByText("保存"));
    expect(screen.getByText("残高は0以上999,999,999以下の整数で入力してください")).toBeDefined();
    expect(fetchMock).toHaveBeenCalledTimes(1);
  });
});

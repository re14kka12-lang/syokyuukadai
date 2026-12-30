// @vitest-environment jsdom
import { cleanup, fireEvent, render, screen } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import TransactionsPage from "./page";

vi.mock("next/navigation", () => ({ usePathname: () => "/transactions" }));
vi.mock("@/components/MonthProvider", () => ({
  MonthSwitcher: () => null,
  useMonth: () => ({ month: "2026-12", period: "1" }),
}));

const rows = Array.from({ length: 150 }, (_, index) => ({
  id: index,
  date: "2026-12-25",
  type: "expense",
  amount: 100,
  categoryId: 1,
  categoryName: "食費",
  categoryColor: "#e8590c",
  memo: `明細${index}`,
}));

afterEach(() => {
  cleanup();
  vi.unstubAllGlobals();
});

describe("一覧", () => {
  it("100件ずつ表示し、続きは「さらに表示」で読み込む", async () => {
    vi.stubGlobal("fetch", async (path: string) => {
      const limit = new URL(path, "http://localhost").searchParams.get("limit");
      return Response.json(path.startsWith("/api/categories") ? [] : rows.slice(0, Number(limit)));
    });
    render(<TransactionsPage />);

    fireEvent.click(await screen.findByText("さらに表示"));
    // 読み込み中も、前の明細は消さない
    expect(screen.getByText("明細0")).toBeDefined();

    expect(await screen.findByText("明細149")).toBeDefined();
    expect(screen.queryByText("さらに表示")).toBeNull();
  });
});

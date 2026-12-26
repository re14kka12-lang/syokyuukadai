import type { Metadata } from "next";
import { MonthProvider } from "@/components/MonthProvider";
import "./globals.css";

export const metadata: Metadata = {
  title: "家計簿アプリ",
  description: "収入と支出を記録し、月ごとの収支を確認する",
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="ja">
      <body>
        <MonthProvider>
          <main>{children}</main>
        </MonthProvider>
      </body>
    </html>
  );
}

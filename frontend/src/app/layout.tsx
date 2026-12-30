import type { Metadata } from "next";
import { AuthGate } from "@/components/AuthGate";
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
        <main>
          <AuthGate>
            <MonthProvider>{children}</MonthProvider>
          </AuthGate>
        </main>
      </body>
    </html>
  );
}

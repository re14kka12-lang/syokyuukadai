"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";

const MENU = [
  { href: "/", label: "ホーム" },
  { href: "/calendar", label: "カレンダー" },
  { href: "/transactions", label: "一覧" },
  { href: "/categories", label: "カテゴリ" },
  { href: "/accounts", label: "口座" },
  { href: "/settings", label: "設定" },
];

/** addHref を指定すると「＋」ボタンを表示する */
export function BottomNav({ addHref }: { addHref?: string }) {
  const pathname = usePathname();

  return (
    <>
      {addHref && (
        <Link href={addHref} className="add" aria-label="収支を登録する">
          ＋
        </Link>
      )}
      <nav className="menu">
        {MENU.map((item) => (
          <Link
            key={item.href}
            href={item.href}
            aria-current={pathname === item.href ? "page" : undefined}
          >
            {item.label}
          </Link>
        ))}
      </nav>
    </>
  );
}

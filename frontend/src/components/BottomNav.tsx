"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";

const MENU = [
  { href: "/", label: "ホーム" },
  { href: "/transactions", label: "一覧" },
  { href: "/categories", label: "カテゴリ" },
];

export function BottomNav({ showAdd = false }: { showAdd?: boolean }) {
  const pathname = usePathname();

  return (
    <>
      {showAdd && (
        <Link href="/transactions/new" className="add" aria-label="収支を登録する">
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

import Link from "next/link";

export default function NotFound() {
  return (
    <>
      <p>ページが見つかりません</p>
      <Link href="/">ホームに戻る</Link>
    </>
  );
}

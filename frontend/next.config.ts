import type { NextConfig } from "next";

// API の場所。本番では、コンテナの中の名前を指定する(ビルド時に決まる)
const API_ORIGIN = process.env.API_ORIGIN ?? "http://127.0.0.1:3001";

const SECURITY_HEADERS = [
  // ほかのサイトの中に埋め込んで操作させられないようにする
  { key: "X-Frame-Options", value: "DENY" },
  {
    key: "Content-Security-Policy",
    value: "frame-ancestors 'none'; base-uri 'self'; form-action 'self'; object-src 'none'",
  },
  { key: "X-Content-Type-Options", value: "nosniff" },
  { key: "Referrer-Policy", value: "no-referrer" },
  { key: "Permissions-Policy", value: "camera=(), microphone=(), geolocation=()" },
];

const nextConfig: NextConfig = {
  // 開発用の丸いボタンが下部メニューに重なるため表示しない
  devIndicators: false,
  output: "standalone",
  poweredByHeader: false,
  async headers() {
    return [{ source: "/:path*", headers: SECURITY_HEADERS }];
  },
  // 画面からの /api へのリクエストを Rails に中継する
  async rewrites() {
    return [{ source: "/api/:path*", destination: `${API_ORIGIN}/api/:path*` }];
  },
};

export default nextConfig;

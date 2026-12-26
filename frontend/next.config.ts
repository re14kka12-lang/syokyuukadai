import type { NextConfig } from "next";

// 画面からの /api へのリクエストを Rails に中継する
const nextConfig: NextConfig = {
  // 開発用の丸いボタンが下部メニューに重なるため表示しない
  devIndicators: false,
  async rewrites() {
    return [{ source: "/api/:path*", destination: "http://127.0.0.1:3001/api/:path*" }];
  },
};

export default nextConfig;

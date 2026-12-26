import type { NextConfig } from "next";

// 画面からの /api へのリクエストを Rails に中継する
const nextConfig: NextConfig = {
  async rewrites() {
    return [{ source: "/api/:path*", destination: "http://127.0.0.1:3001/api/:path*" }];
  },
};

export default nextConfig;

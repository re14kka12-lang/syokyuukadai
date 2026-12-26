// backend/app/models/category.rb の COLORS とそろえる
export const CATEGORY_COLORS = [
  { value: "#e8590c", label: "オレンジ" },
  { value: "#2f9e44", label: "緑" },
  { value: "#1971c2", label: "青" },
  { value: "#ae3ec9", label: "紫" },
  { value: "#c92a2a", label: "赤" },
  { value: "#0c8599", label: "青緑" },
  { value: "#f08c00", label: "黄" },
  { value: "#6741d9", label: "青紫" },
  { value: "#c2255c", label: "ピンク" },
  { value: "#5c940d", label: "黄緑" },
  { value: "#495057", label: "グレー" },
  { value: "#8d5524", label: "茶" },
];

/** 文字が読めるように、背景はカテゴリの色を薄くして使う */
export const tint = (color: string) => ({
  borderLeftColor: color,
  background: `color-mix(in srgb, ${color} 18%, white)`,
});

import { tint } from "@/lib/colors";

export function CategoryBadge({ name, color }: { name: string; color: string }) {
  return (
    <span className="badge" style={tint(color)}>
      {name}
    </span>
  );
}

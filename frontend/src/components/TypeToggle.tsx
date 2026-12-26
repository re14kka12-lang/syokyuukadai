import type { EntryType } from "@/lib/types";

const OPTIONS: { value: EntryType; label: string }[] = [
  { value: "expense", label: "支出" },
  { value: "income", label: "収入" },
];

export function TypeToggle({
  value,
  onChange,
}: {
  value: EntryType;
  onChange: (value: EntryType) => void;
}) {
  return (
    <div className="toggle">
      {OPTIONS.map((option) => (
        <button
          key={option.value}
          type="button"
          aria-pressed={value === option.value}
          onClick={() => onChange(option.value)}
        >
          {option.label}
        </button>
      ))}
    </div>
  );
}

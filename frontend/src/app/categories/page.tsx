"use client";

import { useState } from "react";
import { BottomNav } from "@/components/BottomNav";
import { CategoryBadge } from "@/components/CategoryBadge";
import { TypeToggle } from "@/components/TypeToggle";
import { ApiError, request, useApi } from "@/lib/api";
import { CATEGORY_COLORS } from "@/lib/colors";
import type { Category, EntryType } from "@/lib/types";
import { useSubmit } from "@/lib/useSubmit";
import { validateCategoryName } from "@/lib/validate";

export default function CategoriesPage() {
  const { data, error, reload } = useApi<Category[]>("/api/categories");
  const [type, setType] = useState<EntryType>("expense");
  const [newName, setNewName] = useState("");
  const [editing, setEditing] = useState<Omit<Category, "type"> | null>(null);
  const [message, setMessage] = useState("");
  const { sending, run } = useSubmit();

  async function save(
    event: React.FormEvent,
    name: string,
    action: () => Promise<unknown>,
    done: () => void,
  ) {
    event.preventDefault();
    const problem = validateCategoryName(name);
    setMessage(problem ?? "");
    if (problem) return;
    await run(async () => {
      try {
        await action();
        done();
        reload();
      } catch (failure) {
        const reason = failure instanceof ApiError ? failure.errors.name : undefined;
        setMessage(reason ?? "保存できませんでした");
      }
    });
  }

  return (
    <>
      <header className="title">
        <h1>カテゴリ設定</h1>
      </header>
      <TypeToggle
        value={type}
        onChange={(next) => {
          setType(next);
          setEditing(null);
          setMessage("");
        }}
      />

      {error && <p className="error">{error}</p>}
      {message && <p className="error">{message}</p>}

      <ul className="rows">
        {data
          ?.filter((category) => category.type === type)
          .map((category) => (
            <li key={category.id}>
              {editing?.id === category.id ? (
                <form
                  className="row wrap"
                  onSubmit={(event) =>
                    save(
                      event,
                      editing.name,
                      () =>
                        request(`/api/categories/${category.id}`, "PUT", {
                          name: editing.name,
                          color: editing.color,
                        }),
                      () => setEditing(null),
                    )
                  }
                >
                  <input
                    className="grow"
                    value={editing.name}
                    onChange={(e) => setEditing({ ...editing, name: e.target.value })}
                    aria-label="カテゴリ名"
                    autoFocus
                  />
                  <button type="submit" disabled={sending}>
                    保存
                  </button>
                  <button type="button" onClick={() => setEditing(null)}>
                    中止
                  </button>
                  <div className="swatches" role="group" aria-label="色">
                    {CATEGORY_COLORS.map((color) => (
                      <button
                        key={color.value}
                        type="button"
                        style={{ background: color.value }}
                        aria-label={color.label}
                        aria-pressed={editing.color === color.value}
                        onClick={() => setEditing({ ...editing, color: color.value })}
                      />
                    ))}
                  </div>
                </form>
              ) : (
                <div className="row">
                  <span className="grow">
                    <CategoryBadge name={category.name} color={category.color} />
                  </span>
                  <button
                    type="button"
                    onClick={() =>
                      setEditing({ id: category.id, name: category.name, color: category.color })
                    }
                  >
                    編集
                  </button>
                </div>
              )}
            </li>
          ))}
      </ul>

      <form
        className="row"
        onSubmit={(event) =>
          save(
            event,
            newName,
            () => request("/api/categories", "POST", { name: newName, type }),
            () => setNewName(""),
          )
        }
      >
        <input
          className="grow"
          value={newName}
          onChange={(e) => setNewName(e.target.value)}
          placeholder="新しいカテゴリ名"
          aria-label="新しいカテゴリ名"
        />
        <button type="submit" disabled={sending}>
          追加
        </button>
      </form>
      <BottomNav />
    </>
  );
}

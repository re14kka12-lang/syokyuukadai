// @vitest-environment jsdom
import { cleanup, fireEvent, render, screen } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import { SecretForm } from "./SecretForm";
import { validatePassword } from "@/lib/validate";

afterEach(cleanup);

function setup(send = vi.fn(() => new Promise<unknown>(() => {}))) {
  render(
    <SecretForm
      title="パスワードの変更"
      fields={[{ name: "password", label: "新しい値", confirm: true, check: validatePassword }]}
      send={send}
    />,
  );
  const fill = (value: string, confirm = value) => {
    fireEvent.change(screen.getByLabelText("新しい値"), { target: { value } });
    fireEvent.change(screen.getByLabelText("新しい値（確認）"), { target: { value: confirm } });
  };
  const submit = () => fireEvent.click(screen.getByText("実行"));
  return { send, fill, submit };
}

describe("パスワードなどの入力フォーム", () => {
  it("空欄や、確認用と違う場合は送らない", () => {
    const { send, fill, submit } = setup();

    submit();
    expect(screen.getByText("パスワードを入力してください")).toBeDefined();
    fill("Sakura-2026", "Sakura-2027");
    submit();
    expect(screen.getByText("確認用の入力が一致しません")).toBeDefined();
    expect(send).not.toHaveBeenCalled();
  });

  it("続けて押しても、送るのは1回だけ", () => {
    const { send, fill, submit } = setup();

    fill("Sakura-2026");
    submit();
    submit();
    expect(send).toHaveBeenCalledTimes(1);
  });
});

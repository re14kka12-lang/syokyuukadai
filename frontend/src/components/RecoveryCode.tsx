/** 復旧コードは一度しか表示しない */
export function RecoveryCode({ code, onClose }: { code: string; onClose: () => void }) {
  return (
    <section className="panel">
      <h2>復旧コード</h2>
      <p>
        パスワードを忘れたときに必要です。この画面を閉じると、二度と表示できません。
        紙に書くなどして、安全な場所に保管してください。
      </p>
      <p className="code">{code}</p>
      <button type="button" className="primary" onClick={onClose}>
        保管しました
      </button>
    </section>
  );
}

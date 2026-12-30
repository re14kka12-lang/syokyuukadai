# パスワードとパスコードの強さを確認する
module SecretStrength
  # 英字と数字を混ぜても推測されやすいもの
  COMMON = %w[
    password1 password12 password123 password1234 passw0rd123 qwerty123 qwerty1234 qwertyuiop1
    abc12345 abcd1234 abcde12345 1q2w3e4r 1q2w3e4r5t 1qaz2wsx 1qaz2wsx3edc asdf1234 zaq12wsx
    iloveyou1 admin123 admin1234 welcome123 letmein123 kakeibo123
  ].freeze

  # 問題があれば理由を返す。なければ nil
  def self.problem(secret, label:, min:, email: nil)
    value = secret.to_s
    return "#{label}を入力してください" if value.empty?
    return "#{label}は#{min}文字以上にしてください" if value.length < min
    # bcrypt は 72 バイトより後ろを読まない
    return "#{label}が長すぎます" if value.bytesize > 72
    return "#{label}は英字と数字の両方を使ってください" unless value.match?(/[A-Za-z]/) && value.match?(/\d/)

    lower = value.downcase
    local = email.to_s.split("@").first.to_s.downcase
    weak = COMMON.include?(lower) || lower.chars.uniq.size < 5 || (local.length >= 4 && lower.include?(local))
    "推測されやすい#{label}です。別のものにしてください" if weak
  end
end

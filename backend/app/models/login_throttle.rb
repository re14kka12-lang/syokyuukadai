# ログインと再設定の失敗を数える(数はキャッシュに持つ)
# 他人が間違えても本人が締め出されにくいように、接続元ごとに数える。
# 接続元を変えながら試されないように、ユーザーネームごとの合計にも上限を置く。
# 登録されていないユーザーネームも同じように数え、応答から有無が分からないようにする
class LoginThrottle
  SOURCE_LIMIT = 5
  TOTAL_LIMIT = 30
  # この時間内の失敗を数える
  WINDOW = 1.hour

  def initialize(username, ip)
    name = Digest::SHA256.hexdigest(User.normalize_value_for(:username, username.to_s))
    @limits = { "login:#{name}:#{ip}" => SOURCE_LIMIT, "login:#{name}" => TOTAL_LIMIT }
  end

  def locked?
    @limits.keys.any? { |key| Rails.cache.exist?("#{key}:locked") }
  end

  def failed
    @limits.each do |key, limit|
      next if Rails.cache.increment(key, 1, expires_in: WINDOW) < limit

      Rails.cache.write("#{key}:locked", true, expires_in: Lockable::LOCK_TIME)
      Rails.cache.delete(key)
    end
  end

  def succeeded
    @limits.each_key { |key| Rails.cache.delete(key) }
  end
end

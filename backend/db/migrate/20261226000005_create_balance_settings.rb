class CreateBalanceSettings < ActiveRecord::Migration[8.1]
  def change
    create_table :balance_settings do |t|
      # 記録を始める前の残高。過去の支出が多いとマイナスになることがある
      t.bigint :opening_balance, null: false
      # 2件目を作れないようにする(値は常に1)
      t.integer :singleton, null: false, default: 1
      t.index :singleton, unique: true
    end
  end
end

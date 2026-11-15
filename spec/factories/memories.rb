# == Schema Information
#
# Table name: memories
#
#  id          :bigint           not null, primary key
#  description :text
#  favorite    :boolean          default(FALSE), not null
#  happened_on :date             not null
#  location    :string
#  title       :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  category_id :bigint
#  user_id     :bigint           not null
#
# Indexes
#
#  index_memories_on_category_id              (category_id)
#  index_memories_on_user_id                  (user_id)
#  index_memories_on_user_id_and_happened_on  (user_id,happened_on)
#
# Foreign Keys
#
#  fk_rails_...  (category_id => categories.id) ON DELETE => nullify
#  fk_rails_...  (user_id => users.id)
#
FactoryBot.define do
  factory :memory do
    user
    title { "Viagem a Pirenópolis" }
    description { "Fim de semana com as amigas." }
    happened_on { Date.new(2026, 7, 12) }
    location { "Pirenópolis, GO" }
  end
end

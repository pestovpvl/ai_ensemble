class ApiKey < ApplicationRecord
  belongs_to :ai_provider

  validates :key, presence: true

  def masked_key
    return "" if key.blank?

    visible_tail = key[-4..] || key
    "••••-••••-••••-#{visible_tail}"
  end
end

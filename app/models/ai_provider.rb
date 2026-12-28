class AiProvider < ApplicationRecord
  belongs_to :user
  has_one :api_key, dependent: :destroy

  accepts_nested_attributes_for :api_key, allow_destroy: true

  validates :name, :model_identifier, presence: true
  validates :api_endpoint, format: URI::DEFAULT_PARSER.make_regexp(%w[ http https ]), allow_blank: true

  def short_label
    [ name, model_identifier ].compact.join(" · ")
  end
end

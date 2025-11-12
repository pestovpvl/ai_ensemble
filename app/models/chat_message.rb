class ChatMessage < ApplicationRecord
  ROLES = %w[ user agent ensemble system ].freeze

  belongs_to :chat_session

  validates :content, presence: true
  validates :role, inclusion: { in: ROLES }

  scope :chronologically, -> { order(:created_at) }
end

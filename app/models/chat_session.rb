class ChatSession < ApplicationRecord
  belongs_to :user
  has_many :chat_messages, dependent: :destroy

  validates :title, presence: true

  before_validation :ensure_title

  private

  def ensure_title
    return if title.present?

    return unless user

    next_number = user.chat_sessions.count + 1
    self.title = I18n.t("chat_session.default_title", number: next_number)
  end
end

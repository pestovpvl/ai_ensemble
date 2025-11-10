class User < ApplicationRecord
  has_secure_password

  has_many :ai_providers, dependent: :destroy
  has_many :chat_sessions, dependent: :destroy
  has_many :chat_messages, through: :chat_sessions

  normalizes :email, with: ->(email) { email.strip.downcase } if respond_to?(:normalizes)

  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8 }, allow_nil: true

  def display_handle
    email.to_s.split("@").first
  end
end

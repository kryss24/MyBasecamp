# models/user.rb

require 'bcrypt'

class User < ActiveRecord::Base
  has_secure_password

  validates :username, presence: true, uniqueness: true
  validates :email, presence: true, uniqueness: true,
                    format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 6 }, if: -> { new_record? || !password.nil? }
  has_many :projects, dependent: :destroy
  before_destroy :ensure_not_last_admin, if: :admin?

  private

  def ensure_not_last_admin
    if User.where(admin: true).count <= 1
      errors.add(:base, "Impossible de supprimer le dernier administrateur.")
      throw(:abort)
    end
  end
end

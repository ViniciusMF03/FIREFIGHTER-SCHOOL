class User < ApplicationRecord
  # Only the very first account signs itself up (as commander). Everyone else is registered
  # by a commander and gets an e-mail with their login and a link to create their own password.
  devise :database_authenticatable, :registerable, :recoverable, :rememberable, :validatable

  enum :role, { monitor: 0, commander: 1, viewer: 2 }

  has_many :incidents, dependent: :restrict_with_error
  has_many :canceled_incidents, class_name: "Incident", foreign_key: :canceled_by_id,
           dependent: :restrict_with_error, inverse_of: :canceled_by

  validates :name, presence: true
  validates :position, presence: true, on: :create, if: :pending?
  normalizes :name, :position, with: ->(v) { v.squish }
  validates :role, presence: true

  scope :ordered, -> { order(:name) }
  scope :pending, -> { where(approved_at: nil) }
  scope :approved, -> { where.not(approved_at: nil) }

  POSITION_SUGGESTIONS = [
    "Soldado", "Cabo", "3º Sargento", "2º Sargento", "1º Sargento", "Subtenente",
    "Tenente", "Capitão", "Major", "Monitor(a)", "Professor(a)", "Coordenador(a)", "Diretor(a)"
  ].freeze

  ROLE_LABELS = { "monitor" => "Monitor", "commander" => "Comandante", "viewer" => "Visualizador" }.freeze

  def role_label = ROLE_LABELS[role]

  # Inactive users cannot sign in.
  def approved? = approved_at.present?
  def pending? = !approved?
  def approve!(role:) = update!(role:, approved_at: Time.current, active: true)

  def active_for_authentication? = super && active? && approved?

  def inactive_message
    if pending? then :pending_approval
    elsif !active? then :inactive_account
    else super
    end
  end

  # Used on sign-up: the first account ever becomes the commander; the rest wait.
  def self.register(attrs)
    transaction do
      connection.execute("LOCK TABLE users IN EXCLUSIVE MODE") # two "first" sign-ups at once
      user = new(attrs)
      if exists?
        user.role = :monitor
      else
        user.role = :commander
        user.approved_at = Time.current
      end
      user.save
      user
    end
  end

  # A commander registers someone: the account works at once, with a random password nobody
  # knows until the person picks their own through the link in the welcome e-mail.
  def self.register_by_commander(attrs)
    new(attrs).tap do |user|
      user.password = user.password_confirmation = SecureRandom.base58(32)
      user.approved_at = Time.current
    end
  end

  # E-mails the login and a fresh link to create a password (the old link stops working).
  def send_access_email(by:)
    token = set_reset_password_token
    UserMailer.access(self, token, by).deliver_later
  end

  def can_record_incidents? = monitor? || commander?
end

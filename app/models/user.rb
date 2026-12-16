class User < ApplicationRecord
  # Anyone may sign up, but only the very first account gets in on its own (as commander);
  # every other sign-up waits until a commander approves it and chooses its access.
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

  def can_record_incidents? = monitor? || commander?
end

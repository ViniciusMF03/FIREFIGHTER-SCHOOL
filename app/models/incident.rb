class Incident < ApplicationRecord
  # pending: made by a monitor, waiting for a commander. Only active records count in the score.
  enum :status, { active: 0, canceled: 1, pending: 2, rejected: 3 }

  STATUS_LABELS = { "active" => "Aprovado", "canceled" => "Cancelado", "pending" => "Aguardando aprovação", "rejected" => "Recusado" }.freeze

  belongs_to :student
  belongs_to :infraction
  belongs_to :user
  belongs_to :class_group
  belongs_to :canceled_by, class_name: "User", optional: true
  belongs_to :reviewed_by, class_name: "User", optional: true

  # Points are copied from the infraction so later catalog changes don't alter past records.
  before_validation(on: :create) { self.points = infraction&.points if points.nil? }
  # So is the class: reports of past years keep the class the student was in.
  before_validation(on: :create) { self.class_group ||= student&.class_group }
  before_validation(on: :create) { self.occurred_at ||= Time.current }

  validates :points, presence: true
  validates :occurred_at, presence: true
  # Every new record must say where it happened and what happened. Old records without them
  # still count and can still be approved, rejected or canceled.
  validates :location, :description, presence: true, on: :create
  validates :description, length: { minimum: 5, message: "precisa ter pelo menos 5 caracteres" }, on: :create, allow_blank: true
  validates :cancel_reason, presence: true, if: :canceled?
  validates :reject_reason, presence: true, if: :rejected?
  validate :student_and_infraction_active, on: :create

  scope :recent_first, -> { order(occurred_at: :desc, id: :desc) }

  def status_label = STATUS_LABELS[status]

  # Points stop or never start counting, so the badge shows them struck through.
  def counts? = active?

  # Each change locks the row and checks the status again, so two commanders clicking at the same
  # moment can't both act (and guardians are never e-mailed twice). Returns false if it was too late.
  def approve!(by:)
    transition!(from: :pending) { update!(status: :active, reviewed_by: by, reviewed_at: Time.current) }
  end

  def reject!(by:, reason:)
    transition!(from: :pending) { update!(status: :rejected, reviewed_by: by, reviewed_at: Time.current, reject_reason: reason) }
  end

  # Records are never deleted: canceling keeps the original plus who/why/when.
  def cancel!(by:, reason:)
    transition!(from: :active) { update!(status: :canceled, canceled_by: by, cancel_reason: reason, canceled_at: Time.current) }
  end

  private

  def transition!(from:)
    with_lock do
      next false unless status == from.to_s
      yield
      true
    end
  end

  def student_and_infraction_active
    errors.add(:student, "está inativo") if student && !student.active?
    errors.add(:infraction, "está inativa") if infraction && !infraction.active?
  end
end

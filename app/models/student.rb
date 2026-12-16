class Student < ApplicationRecord
  BASE_SCORE = BigDecimal("10.0")

  belongs_to :class_group
  has_many :incidents, dependent: :restrict_with_error
  has_many :guardians, -> { order(:id) }, dependent: :destroy, inverse_of: :student
  accepts_nested_attributes_for :guardians, allow_destroy: true, reject_if: ->(attrs) {
    attrs["id"].blank? && attrs.values_at("name", "phone", "email").all?(&:blank?)
  }

  validates :full_name, presence: true
  validates :registration_number, presence: true, uniqueness: true

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:full_name) }
  scope :search, ->(term) {
    next all if term.blank?
    like = "%#{sanitize_sql_like(term.strip)}%"
    where("students.full_name ILIKE :q OR students.registration_number ILIKE :q", q: like)
  }

  # score = BASE_SCORE + sum(points of active incidents)
  def score
    BASE_SCORE + incidents.active.sum(:points)
  end

  # Adds a `score` column to a relation, to avoid N+1 in listings.
  def self.with_score
    select(<<~SQL.squish)
      students.*,
      #{BASE_SCORE} + COALESCE((SELECT SUM(i.points) FROM incidents i
                                WHERE i.student_id = students.id AND i.status = #{Incident.statuses[:active]}), 0) AS computed_score
    SQL
  end

  def display_score
    has_attribute?(:computed_score) ? self[:computed_score] : score
  end
end

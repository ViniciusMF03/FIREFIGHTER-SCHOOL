class ClassGroup < ApplicationRecord
  enum :shift, { morning: 0, afternoon: 1 }

  SHIFT_LABELS = { "morning" => "Manhã", "afternoon" => "Tarde" }.freeze

  has_many :students, dependent: :restrict_with_error
  has_many :incidents, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: { scope: :year, case_sensitive: false }
  validates :year, presence: true, numericality: { only_integer: true, greater_than: 2000 }
  validates :shift, presence: true

  scope :ordered, -> { order(year: :desc, name: :asc) }

  def shift_label = SHIFT_LABELS[shift]
  def to_s = "#{name} (#{year})"
end

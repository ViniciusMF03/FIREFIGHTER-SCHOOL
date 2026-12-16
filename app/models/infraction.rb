class Infraction < ApplicationRecord
  enum :category, { light: 0, medium: 1, serious: 2, commendation: 3 }

  CATEGORY_LABELS = {
    "light" => "Leve", "medium" => "Média", "serious" => "Grave", "commendation" => "Elogio"
  }.freeze

  has_many :incidents, dependent: :restrict_with_error

  validates :code, presence: true, uniqueness: { case_sensitive: false }
  validates :description, presence: true
  validates :category, presence: true
  validates :points, presence: true, numericality: { other_than: 0 }
  validate :sign_matches_category

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:category, :code) }

  def category_label = CATEGORY_LABELS[category]
  def to_s = "#{code} – #{description} (#{format('%+.2f', points).tr('.', ',')})"

  private

  def sign_matches_category
    return if points.blank? || category.blank?
    if commendation? && points.negative?
      errors.add(:points, "deve ser positivo para elogios")
    elsif !commendation? && points.positive?
      errors.add(:points, "deve ser negativo para infrações")
    end
  end
end

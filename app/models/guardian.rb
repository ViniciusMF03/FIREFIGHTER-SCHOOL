class Guardian < ApplicationRecord
  enum :relationship, { mother: 0, father: 1, legal_guardian: 2, grandparent: 3, other: 4 }

  RELATIONSHIP_LABELS = {
    "mother" => "Mãe", "father" => "Pai", "legal_guardian" => "Responsável legal",
    "grandparent" => "Avô/Avó", "other" => "Outro"
  }.freeze

  belongs_to :student

  normalizes :name, with: ->(v) { v.squish }
  normalizes :phone, :email, with: ->(v) { v.strip.presence }

  validates :name, presence: true
  validates :relationship, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validate :contact_present
  validate :phone_has_enough_digits

  def relationship_label = RELATIONSHIP_LABELS[relationship]
  def phone_digits = phone.to_s.gsub(/\D/, "")

  # (67) 99999-8888 / (67) 3333-4444; anything else is shown as typed.
  def formatted_phone
    case phone_digits
    when /\A(\d{2})(\d{4,5})(\d{4})\z/ then "(#{$1}) #{$2}-#{$3}"
    else phone
    end
  end

  # Brazilian mobile numbers (DDD + 9 + 8 digits) in the international form WhatsApp needs,
  # e.g. 5567999998888. Landlines and anything else give nil: they can't get WhatsApp messages.
  def whatsapp_number
    case phone_digits
    when /\A\d{2}9\d{8}\z/ then "55#{phone_digits}"
    when /\A55\d{2}9\d{8}\z/ then phone_digits
    end
  end

  def contact = [ formatted_phone, email ].compact_blank.join(" · ")
  def to_s = "#{name} (#{relationship_label}): #{contact}"

  private

  def contact_present
    errors.add(:base, "Informe telefone ou e-mail do responsável") if phone.blank? && email.blank?
  end

  def phone_has_enough_digits
    return if phone.blank?
    errors.add(:phone, "deve ter DDD e número") unless phone_digits.length.between?(10, 13)
  end
end

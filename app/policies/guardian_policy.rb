# Family contact data (LGPD): only the commander and the school coordination see it.
class GuardianPolicy < ApplicationPolicy
  def index? = commander? || user&.viewer?
  def show? = index?
end

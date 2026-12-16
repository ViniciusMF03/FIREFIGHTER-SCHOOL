class IncidentPolicy < ApplicationPolicy
  def index? = signed_in?
  def show? = commander? || user.viewer? || record.user_id == user.id
  def create? = staff?
  def cancel? = commander? && record.active?
  def approve? = commander? && record.pending?
  def reject? = approve?
  def update? = false
  def destroy? = false # records are never deleted

  # Reports: monitors see only their own records.
  class Scope < ApplicationPolicy::Scope
    def resolve
      user.monitor? ? scope.where(user_id: user.id) : scope.all
    end
  end
end

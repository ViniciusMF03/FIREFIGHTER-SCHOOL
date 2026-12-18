class UserPolicy < CommanderOnlyPolicy
  def destroy? = false # deactivate instead; records keep their author
  def approve? = commander? && record.pending?
  def reject? = commander? && record.pending?
  def send_access? = commander? && record.approved? && record.active?
end

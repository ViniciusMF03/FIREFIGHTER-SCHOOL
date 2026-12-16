class InfractionPolicy < CommanderOnlyPolicy
  def destroy? = false # deactivate instead, to keep history consistent
end

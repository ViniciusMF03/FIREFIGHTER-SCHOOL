# Everyone signed in has reports; IncidentPolicy::Scope limits monitors to their own records.
class ReportPolicy < ApplicationPolicy
  def show? = signed_in?
end

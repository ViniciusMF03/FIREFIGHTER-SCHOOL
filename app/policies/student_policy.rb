class StudentPolicy < ApplicationPolicy
  def index? = signed_in?
  def show? = signed_in?
  def create? = commander?
  def update? = commander?
  def destroy? = false # deactivate instead
  def import? = commander?

  class Scope < ApplicationPolicy::Scope
    def resolve = scope.all
  end
end

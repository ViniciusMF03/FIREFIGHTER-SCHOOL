# Base for resources only the commander manages (catalog, users, classes).
class CommanderOnlyPolicy < ApplicationPolicy
  def index? = commander?
  def show? = commander?
  def create? = commander?
  def update? = commander?
  def destroy? = commander?

  class Scope < ApplicationPolicy::Scope
    def resolve = user&.commander? ? scope.all : scope.none
  end
end

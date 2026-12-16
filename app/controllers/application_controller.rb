class ApplicationController < ActionController::Base
  include Pundit::Authorization

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  before_action :authenticate_user!
  after_action :verify_authorized, unless: :devise_controller?

  # A link from a page that is out of date (e.g. a sign-up another commander already refused).
  rescue_from ActiveRecord::RecordNotFound do
    redirect_back_or_to root_path, alert: "Esse item não existe mais. A página foi atualizada."
  end

  rescue_from Pundit::NotAuthorizedError do
    redirect_back_or_to root_path, alert: "Você não tem permissão para esta ação."
  end
end

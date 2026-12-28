class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  around_action :switch_locale

  helper_method :current_user, :signed_in?

  private

  def switch_locale(&action)
    locale = locale_from_params || available_locale(cookies[:locale]) || locale_from_accept_language || I18n.default_locale
    cookies.permanent[:locale] = locale.to_s if locale_from_params
    I18n.with_locale(locale, &action)
  end

  def locale_from_params
    available_locale(params[:locale])
  end

  def locale_from_accept_language
    request.env["HTTP_ACCEPT_LANGUAGE"].to_s.scan(/([a-z]{2})(?:-[A-Za-z]{2})?/i).flatten
      .lazy.filter_map { |code| available_locale(code) }.first
  end

  def available_locale(value)
    value = value.to_s.downcase
    I18n.available_locales.map(&:to_s).include?(value) ? value.to_sym : nil
  end

  def current_user
    return @current_user if defined?(@current_user)

    @current_user = User.find_by(id: session[:user_id])
  end

  def signed_in?
    current_user.present?
  end

  def require_login
    return if signed_in?

    redirect_to login_path, alert: t("flash.login_required")
  end
end

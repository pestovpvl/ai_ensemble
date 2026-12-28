class SessionsController < ApplicationController
  before_action :redirect_if_signed_in, only: %i[new create]

  def new
  end

  def create
    user = User.find_by(email: session_params[:email].downcase)

    if user&.authenticate(session_params[:password])
      reset_session
      session[:user_id] = user.id
      redirect_to dashboard_path, notice: t("flash.welcome_back", name: user.display_handle)
    else
      flash.now[:alert] = t("flash.invalid_credentials")
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    reset_session
    redirect_to root_path, notice: t("flash.signed_out")
  end

  private

  def session_params
    params.require(:session).permit(:email, :password)
  end

  def redirect_if_signed_in
    return unless signed_in?

    redirect_to dashboard_path, notice: t("flash.already_signed_in")
  end
end

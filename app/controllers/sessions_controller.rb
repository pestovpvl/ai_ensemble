class SessionsController < ApplicationController
  before_action :redirect_if_signed_in, only: %i[new create]

  def new
  end

  def create
    user = User.find_by(email: session_params[:email].downcase)

    if user&.authenticate(session_params[:password])
      reset_session
      session[:user_id] = user.id
      redirect_to dashboard_path, notice: "С возвращением, #{user.display_handle}!"
    else
      flash.now[:alert] = "Неверный email или пароль."
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    reset_session
    redirect_to root_path, notice: "Вы вышли из аккаунта."
  end

  private

  def session_params
    params.require(:session).permit(:email, :password)
  end

  def redirect_if_signed_in
    return unless signed_in?

    redirect_to dashboard_path, notice: "Вы уже вошли в систему."
  end
end

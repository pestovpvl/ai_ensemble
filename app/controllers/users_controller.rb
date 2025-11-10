class UsersController < ApplicationController
  before_action :redirect_if_signed_in, only: %i[new create]

  def new
    @user = User.new
  end

  def create
    @user = User.new(user_params)

    if @user.save
      reset_session
      session[:user_id] = @user.id
      redirect_to dashboard_path, notice: "Добро пожаловать! Аккаунт создан."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def user_params
    params.require(:user).permit(:email, :password, :password_confirmation)
  end

  def redirect_if_signed_in
    return unless signed_in?

    redirect_to dashboard_path, notice: "Вы уже вошли в систему."
  end
end

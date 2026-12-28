class AiProvidersController < ApplicationController
  before_action :require_login
  before_action :set_ai_provider, only: %i[edit update destroy]

  def index
    @ai_providers = current_user.ai_providers.includes(:api_key).order(created_at: :desc)
  end

  def new
    @ai_provider = current_user.ai_providers.build
    @ai_provider.build_api_key
  end

  def edit
    @ai_provider.build_api_key unless @ai_provider.api_key
  end

  def create
    @ai_provider = current_user.ai_providers.build(ai_provider_params)
    @ai_provider.build_api_key unless @ai_provider.api_key

    if @ai_provider.save
      redirect_to ai_providers_path, notice: t("flash.provider_created")
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    if @ai_provider.update(ai_provider_params(allow_blank_key: true))
      redirect_to ai_providers_path, notice: t("flash.provider_updated")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @ai_provider.destroy
    redirect_to ai_providers_path, notice: t("flash.provider_destroyed")
  end

  private

  def set_ai_provider
    @ai_provider = current_user.ai_providers.find(params[:id])
  end

  def ai_provider_params(allow_blank_key: false)
    permitted = params.require(:ai_provider).permit(
      :name,
      :api_endpoint,
      :model_identifier,
      api_key_attributes: %i[id key _destroy]
    )

    if allow_blank_key && permitted[:api_key_attributes].present? && permitted[:api_key_attributes][:key].blank?
      permitted.delete(:api_key_attributes)
    end

    permitted
  end
end

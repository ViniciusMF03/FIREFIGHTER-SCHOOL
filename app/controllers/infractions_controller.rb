class InfractionsController < ApplicationController
  before_action :set_infraction, only: [ :edit, :update ]

  def index
    authorize Infraction
    @infractions = policy_scope(Infraction).ordered
  end

  def new
    @infraction = authorize Infraction.new
  end

  def create
    @infraction = authorize Infraction.new(infraction_params)
    if @infraction.save
      redirect_to infractions_path, notice: "Item do regimento criado."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit; end

  def update
    if @infraction.update(infraction_params)
      redirect_to infractions_path, notice: "Item atualizado. Registros anteriores mantêm a pontuação original."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_infraction
    @infraction = authorize Infraction.find(params[:id])
  end

  def infraction_params
    params.expect(infraction: [ :code, :description, :category, :points, :active ])
  end
end

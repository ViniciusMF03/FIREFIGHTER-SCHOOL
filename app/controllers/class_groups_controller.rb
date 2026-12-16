class ClassGroupsController < ApplicationController
  before_action :set_class_group, only: [ :edit, :update, :destroy ]

  def index
    authorize ClassGroup
    @class_groups = policy_scope(ClassGroup).ordered.left_joins(:students)
                      .select("class_groups.*, COUNT(students.id) AS students_count").group(:id)
  end

  def new
    @class_group = authorize ClassGroup.new(year: Date.current.year)
  end

  def create
    @class_group = authorize ClassGroup.new(class_group_params)
    if @class_group.save
      redirect_to class_groups_path, notice: "Turma criada."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit; end

  def update
    if @class_group.update(class_group_params)
      redirect_to class_groups_path, notice: "Turma atualizada."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    if @class_group.destroy
      redirect_to class_groups_path, notice: "Turma excluída."
    else
      redirect_to class_groups_path, alert: "Não é possível excluir uma turma com alunos ou registros."
    end
  end

  private

  def set_class_group
    @class_group = authorize ClassGroup.find(params[:id])
  end

  def class_group_params
    params.expect(class_group: [ :name, :grade, :shift, :year ])
  end
end

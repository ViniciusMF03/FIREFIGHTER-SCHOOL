class StudentsController < ApplicationController
  before_action :set_student, only: [ :show, :edit, :update ]

  def index
    authorize Student
    @query = params[:q].to_s
    @class_group_id = params[:class_group_id].presence
    @class_groups = ClassGroup.ordered
    scope = policy_scope(Student).includes(:class_group).with_score.search(@query).ordered
    scope = scope.where(class_group_id: @class_group_id) if @class_group_id
    scope = scope.active unless params[:inactive] == "1" && current_user.commander?
    @students = scope.limit(100)
  end

  def show
    @incidents = @student.incidents.includes(:infraction, :user, :canceled_by, :reviewed_by).recent_first
  end

  def new
    @student = authorize Student.new(class_group_id: params[:class_group_id])
  end

  def create
    @student = authorize Student.new(student_params)
    if @student.save
      redirect_to @student, notice: "Aluno cadastrado."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit; end

  def update
    if @student.update(student_params)
      redirect_to @student, notice: "Aluno atualizado."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def import_form
    authorize Student, :import?
  end

  def import
    authorize Student, :import?
    if params[:file].blank?
      redirect_to import_students_path, alert: "Selecione um arquivo CSV." and return
    end
    @result = StudentImport.new(params[:file].read, year: params[:year].presence&.to_i).call
    render :import_form, status: (@result.errors.any? ? :unprocessable_content : :ok)
  end

  private

  def set_student
    @student = authorize Student.find(params[:id])
  end

  def student_params
    params.expect(student: [ :full_name, :registration_number, :class_group_id, :active,
                            guardians_attributes: [ [ :id, :name, :relationship, :phone, :email, :_destroy ] ] ])
  end
end

class Api::CategoriesController < ApplicationController
  def index
    render json: current_user.categories.order(:id).map { CategorySerializer.new(_1) }
  end

  def create
    save(current_user.categories.new(params.permit(:name, :type, :color)), :created)
  end

  # 種類は変えられない(登録済みの収支と食い違うため)
  def update
    category = current_user.categories.find(params[:id])
    input = params.permit(:name, :color)
    category.name = input[:name].to_s
    category.color = input[:color] if input.key?(:color)
    save(category, :ok)
  end

  private

  def save(category, status)
    if category.save
      render json: CategorySerializer.new(category), status:
    else
      render_errors(category)
    end
  end
end

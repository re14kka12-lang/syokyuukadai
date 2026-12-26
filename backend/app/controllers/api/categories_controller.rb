class Api::CategoriesController < ApplicationController
  def index
    render json: Category.order(:id)
  end

  def create
    save(Category.new(params.permit(:name, :type)), :created)
  end

  # 種類は変えられない(登録済みの収支と食い違うため)
  def update
    category = Category.find(params[:id])
    category.name = params.permit(:name)[:name].to_s
    save(category, :ok)
  end

  private

  def save(category, status)
    if category.save
      render json: category, status:
    else
      render_errors(category)
    end
  end
end

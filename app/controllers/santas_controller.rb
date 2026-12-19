class SantasController < ApplicationController
  def show
    @santa = Santa.find_by(permalink: params[:permalink])
  end

  # The page where a santa works on their own wishlist.
  def wishlist
    @santa = Santa.find_by(permalink: params[:permalink])
  end

  # Called in the background by the wishlist page, which saves the whole list
  # a few seconds after the santa stops typing.
  def update
    @santa = Santa.find_by(permalink: params[:permalink])
    if @santa.update(wishlist: wishlist_params)
      head :no_content
    else
      # index is the item's position among the rows that aren't blank.
      problems = @santa.errors.map { |error| { index: error.options[:index], message: error.message } }
      render json: { errors: problems }, status: 422
    end
  end

  private

  # A list of { name, link } rows from the form. Empty when every row was removed.
  def wishlist_params
    params.fetch(:santa, {}).permit(wishlist: [:name, :link])[:wishlist] || []
  end
end

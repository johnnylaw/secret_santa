class SantasController < ApplicationController
  def show
    @santa = Santa.find_by(permalink: params[:permalink])
  end

  def update
    @santa = Santa.find_by(permalink: params[:permalink])
    if @santa.update(wishlist: wishlist_params)
      redirect_to action: :show, permalink: @santa.permalink, notice: 'Wishlist updated successfully.'
    else
      render :show, status: 422
    end
  end

  private

  # A list of { name, link } rows from the form. Empty when every row was removed.
  def wishlist_params
    params.fetch(:santa, {}).permit(wishlist: [:name, :link])[:wishlist] || []
  end
end

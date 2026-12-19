# Replaces the free-text preferences column with a wishlist: a list of gift
# ideas, each with a name and an optional link.
#
#   [{ "name" => "Wool socks", "link" => "https://example.com/socks" }]
#
# The column is json rather than jsonb because the database is SQLite.
# Any existing preferences text is discarded.
class ReplaceSantaPreferencesWithWishlist < ActiveRecord::Migration[7.1]
  def change
    remove_column :santas, :preferences, :text, default: "", null: false
    add_column :santas, :wishlist, :json, default: [], null: false
  end
end

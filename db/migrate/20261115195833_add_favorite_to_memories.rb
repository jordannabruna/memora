class AddFavoriteToMemories < ActiveRecord::Migration[8.1]
  def change
    # Marked from the timeline or the detail screen, never through the edit form. Not null with a
    # false default, so "not a favorite" is a plain value and the favorites filter is a plain
    # equality, never a NULL check.
    add_column :memories, :favorite, :boolean, default: false, null: false
  end
end

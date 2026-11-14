class AddCategoryToMemories < ActiveRecord::Migration[8.1]
  def change
    # Optional on purpose: a memory without a category is the normal, permanent state for most of
    # them. Deleting a category nullifies this column (Category has_many dependent: :nullify); the
    # database does the same if a row ever disappears some other way, so a memory is never lost
    # with its category.
    add_reference :memories, :category, null: true, foreign_key: { on_delete: :nullify }
  end
end

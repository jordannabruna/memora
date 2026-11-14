class CreateCategories < ActiveRecord::Migration[8.1]
  def change
    # A person's own way of grouping memories (Viagens, Família, Faculdade…): a table of the
    # user's, not a fixed enum, so a new category never needs a deploy. color names a tone of the
    # product's palette (Category::COLORS), never a free hex, so every pill stays readable.
    create_table :categories do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.string :name, null: false
      t.string :color, null: false

      t.timestamps
    end

    # One name per person, ignoring case: "Viagens" and "viagens" are the same category. Also the
    # index behind every lookup of a person's categories.
    add_index :categories, "user_id, lower(name)", unique: true, name: "index_categories_on_user_id_and_lower_name"
  end
end

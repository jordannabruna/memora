class CreateAlbums < ActiveRecord::Migration[8.1]
  def change
    # Presentation-only container, one per memory. Every attribute has its neutral default in
    # the database itself, so an album is complete the moment it exists.
    create_table :albums do |t|
      t.references :memory, null: false, foreign_key: true, index: { unique: true }
      t.string :layout, null: false, default: "two_columns"
      t.string :filter, null: false, default: "original"
      t.integer :brightness, null: false, default: 0
      t.integer :contrast, null: false, default: 0
      t.integer :saturation, null: false, default: 0

      t.timestamps
    end
  end
end

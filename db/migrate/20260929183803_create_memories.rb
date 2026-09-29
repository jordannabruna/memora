class CreateMemories < ActiveRecord::Migration[8.1]
  def change
    # No latitude/longitude columns: the TCC diagram has them, but the map is out of the MVP and
    # location is free text (docs/kickoff.md §13) — they'd be columns that are always null.
    create_table :memories do |t|
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false
      t.text :description
      t.date :happened_on, null: false
      t.string :location

      t.timestamps
    end

    # happened_on — not created_at — is what every product query orders and filters by.
    add_index :memories, [ :user_id, :happened_on ]
  end
end

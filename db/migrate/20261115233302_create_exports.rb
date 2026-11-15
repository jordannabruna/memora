class CreateExports < ActiveRecord::Migration[8.1]
  def change
    # One request for a package of everything the person kept. Its status walks requested →
    # processing → completed or failed; the counts let the screen show how far the background job
    # got, and every step touches updated_at, which tells a job that died with the instance from
    # one that is still working. expires_at is set when the package is delivered (sc-287).
    create_table :exports do |t|
      t.references :user, null: false, foreign_key: true
      t.string :status, null: false, default: "requested"
      t.integer :memories_total, null: false, default: 0
      t.integer :memories_done, null: false, default: 0
      t.datetime :expires_at

      t.timestamps
    end
  end
end

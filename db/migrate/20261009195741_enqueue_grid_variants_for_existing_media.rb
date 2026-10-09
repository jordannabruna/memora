# Photos attached before derivatives moved to a background job have no grid variant and no job
# on its way to generate one: the album would show them as "being prepared" forever. This
# enqueues the job for each of them. It does nothing for a photo whose variant already exists.
class EnqueueGridVariantsForExistingMedia < ActiveRecord::Migration[8.1]
  def up
    ActiveStorage::Attachment.where(record_type: "Media", name: "file").find_each do |attachment|
      ActiveStorage::TransformJob.perform_later(attachment.blob, attachment.variant(:grid).variation.transformations)
    end
  end

  def down
  end
end

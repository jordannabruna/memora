# == Schema Information
#
# Table name: users
#
#  id                    :bigint           not null, primary key
#  avatar_url            :string
#  deletion_requested_at :datetime
#  email                 :string           not null
#  google_uid            :string           not null
#  name                  :string
#  tutorial_seen_at      :datetime
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#
# Indexes
#
#  index_users_on_deletion_requested_at  (deletion_requested_at)
#  index_users_on_google_uid             (google_uid) UNIQUE
#

require "rails_helper"

RSpec.describe User, type: :model do
  it "has a valid factory" do
    expect(build(:user)).to be_valid
  end

  it "requires an email" do
    expect(build(:user, email: nil)).not_to be_valid
  end

  it "requires a google_uid" do
    expect(build(:user, google_uid: nil)).not_to be_valid
  end

  it "requires google_uid to be unique" do
    existing = create(:user)

    expect(build(:user, google_uid: existing.google_uid)).not_to be_valid
  end

  describe "name" do
    it "is squished, and no longer than 60 characters" do
      user = build(:user, name: "  Ana   Souza ")
      expect(user.name).to eq("Ana Souza")

      user.name = "a" * 61
      expect(user).not_to be_valid
    end

    it "may be missing on an account, but not when edited on the profile" do
      user = build(:user, name: nil)

      expect(user).to be_valid
      expect(user.valid?(:profile)).to be(false)
    end
  end

  describe "avatar" do
    include ActiveJob::TestHelper

    let(:user) { create(:user) }
    let(:image) { GoogleAvatar::Image.new(io: StringIO.new(file_fixture("photo.jpg").binread), content_type: "image/jpeg") }

    it "schedules the copy while the account has no avatar of its own and Google gave one" do
      expect { user.copy_avatar_later }.to have_enqueued_job(CopyGoogleAvatarJob).with(user)
    end

    it "schedules nothing without a Google URL, or once the copy exists" do
      user.update!(avatar_url: nil)
      expect { user.copy_avatar_later }.not_to have_enqueued_job(CopyGoogleAvatarJob)

      user.update!(avatar_url: "https://lh3.googleusercontent.com/a/photo.jpg")
      user.avatar.attach(io: image.io, filename: "avatar", content_type: "image/jpeg")
      expect { user.copy_avatar_later }.not_to have_enqueued_job(CopyGoogleAvatarJob)
    end

    it "attaches the downloaded image, telling it worked" do
      allow_any_instance_of(GoogleAvatar).to receive(:download).and_return(image)

      expect(user.copy_avatar_from_google).to be(true)
      expect(user.avatar.blob.content_type).to eq("image/jpeg")
    end

    it "leaves the account without an avatar when the download fails" do
      allow_any_instance_of(GoogleAvatar).to receive(:download).and_return(nil)

      expect(user.copy_avatar_from_google).to be(false)
      expect(user.avatar).not_to be_attached
    end

    it "shows only the derivative, once the background job has generated it" do
      expect(user.avatar_thumbnail).to be_nil

      user.avatar.attach(io: image.io, filename: "avatar", content_type: "image/jpeg")
      expect(user.avatar_thumbnail).to be_nil

      user.avatar.variant(:thumb).processed
      expect(user.avatar_thumbnail).to be_present
    end

    it "is purged with the account" do
      user.avatar.attach(io: image.io, filename: "avatar", content_type: "image/jpeg")
      blob = user.avatar.blob

      perform_enqueued_jobs { user.destroy! }

      expect(ActiveStorage::Blob.exists?(blob.id)).to be(false)
    end
  end

  describe "#memories_count and #media_count" do
    it "count only the person's memories and their photos across every album" do
      user = create(:user)
      first, second = create(:memory, user:), create(:memory, user:)
      2.times { create(:media, album: first.album) }
      create(:media, album: second.album)
      create(:media)

      expect(user.memories_count).to eq(2)
      expect(user.media_count).to eq(3)
    end
  end

  it "destroys its memories, and their albums, with it" do
    user = create(:user)
    create_list(:memory, 2, user: user)

    expect { user.destroy }.to change(Memory, :count).by(-2).and change(Album, :count).by(-2)
  end

  describe "#erase!" do
    include ActiveJob::TestHelper

    let(:photo_file) { -> { Rack::Test::UploadedFile.new(file_fixture("photo.jpg"), "image/jpeg") } }

    # An account with something of every kind that holds a row or a file: a memory with a photo
    # and its derivative, stickers on the album and on the photo, a category, an export with its
    # package, and the avatar with its own.
    def account_with_everything
      create(:user, :pending_deletion).tap do |user|
        memory = create(:memory, user:, category: create(:category, user:))
        photo = create(:media, album: memory.album, file: photo_file.call)
        photo.file.variant(:grid).processed
        create(:sticker, album: memory.album)
        create(:sticker, media: photo)
        create(:memory, user:) # without photos
        create(:export, user:, status: :completed, expires_at: 1.day.from_now)
          .package.attach(io: StringIO.new("zip"), filename: "memora.zip", content_type: "application/zip")
        user.avatar.attach(io: photo_file.call, filename: "avatar", content_type: "image/jpeg")
        user.avatar.variant(:thumb).processed
      end
    end

    # Every row and file left in the app, by kind.
    def residue
      {
        users: User.count, memories: Memory.count, albums: Album.count, media: Media.count,
        stickers: Sticker.count, categories: Category.count, exports: Export.count,
        attachments: ActiveStorage::Attachment.count,
        variant_records: ActiveStorage::VariantRecord.count, blobs: ActiveStorage::Blob.count
      }
    end

    it "leaves no row and no file of the account behind, and touches no one else's" do
      user = account_with_everything
      blobs = ActiveStorage::Blob.all.to_a
      expect(blobs.size).to eq(5) # photo, its derivative, package, avatar, its derivative
      someone_else = account_with_everything
      before = residue

      perform_enqueued_jobs { user.erase! }

      expect(residue).to eq(before.transform_values { |count| count / 2 })
      expect(blobs.map { |blob| blob.service.exist?(blob.key) }).to all(be(false))
      expect(someone_else.reload.memories.count).to eq(2)
    end

    it "then has the person's trail deleted at PostHog, by the internal id" do
      user = create(:user, :pending_deletion)

      expect { user.erase! }.to have_enqueued_job(ForgetAnalyticsPersonJob).with(user.id.to_s)
    end

    it "leaves alone an account that took its request back after the job was enqueued" do
      user = create(:user, :pending_deletion)
      create(:memory, user:)
      enqueued = User.find(user.id) # what the job loads, before the person cancels
      user.cancel_deletion!

      expect { enqueued.erase! }.not_to have_enqueued_job(ForgetAnalyticsPersonJob)
      expect(user.reload.memories.count).to eq(1)
    end

    it "never erases an account whose deletion was never requested" do
      user = create(:user)

      user.erase!

      expect(User.exists?(user.id)).to be(true)
    end
  end

  describe "the regret window" do
    include ActiveSupport::Testing::TimeHelpers

    it "lasts thirty days" do
      expect(User::DELETION_WINDOW).to eq(30.days)
    end

    it "starts when the deletion is requested, erasing nothing" do
      user = create(:user)
      create(:memory, user:)

      freeze_time do
        user.request_deletion!

        expect(user.reload).to be_pending_deletion
        expect(user.erases_at).to eq(30.days.from_now)
      end
      expect(user.memories.count).to eq(1)
    end

    it "keeps its original date when asked again" do
      user = create(:user, deletion_requested_at: 3.days.ago)

      expect { user.request_deletion! }.not_to(change { user.reload.deletion_requested_at })
    end

    it "is cleared completely when the request is taken back" do
      user = create(:user, :pending_deletion)

      user.cancel_deletion!

      expect(user.reload.deletion_requested_at).to be_nil
      expect(user).not_to be_pending_deletion
      expect(user.erases_at).to be_nil
    end

    it "is due for erasure once over, and not a moment before" do
      over = create(:user, deletion_requested_at: 30.days.ago - 1.minute)
      running = create(:user, deletion_requested_at: 30.days.ago + 1.minute)
      create(:user) # never requested

      expect(User.due_for_erasure).to contain_exactly(over)
      expect(running).to be_pending_deletion
    end
  end

  describe "the first-use tutorial" do
    include ActiveSupport::Testing::TimeHelpers

    it "is due for a new account and records when it was seen" do
      user = create(:user, :new_to_memora)
      expect(user).to be_tutorial_due

      freeze_time do
        user.see_tutorial!
        expect(user.reload.tutorial_seen_at).to eq(Time.current)
      end
      expect(user).not_to be_tutorial_due
    end

    it "keeps the first date when the tutorial is seen again from the profile" do
      user = create(:user, tutorial_seen_at: 3.days.ago.round)

      expect { user.see_tutorial! }.not_to change { user.reload.tutorial_seen_at }
    end

    it "is not due while the account waits out its deletion window" do
      expect(build(:user, :new_to_memora, :pending_deletion)).not_to be_tutorial_due
    end
  end
end

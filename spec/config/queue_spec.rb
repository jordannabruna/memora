require "rails_helper"

RSpec.describe "config/queue.yml" do
  let(:workers) { Rails.application.config_for(:queue, env: "production").fetch(:workers) }

  # The queue a job class is enqueued to. Action Mailer's delivery job takes it from the mailer it
  # is given, so it needs one to answer (the product sends no email, but the job exists all the same).
  def queue_of(job)
    job == ActionMailer::MailDeliveryJob ? job.new("ApplicationMailer").queue_name : job.new.queue_name
  end

  it "has a production worker for the queue of every job, the app's and the frameworks'" do
    Rails.application.eager_load!
    queues = ActiveJob::Base.descendants.map { |job| queue_of(job) }.uniq
    served = workers.flat_map { |worker| Array(worker[:queues]) }

    expect(queues - served).to be_empty unless served.include?("*")
  end

  it "gives the export package a worker of its own" do
    export_workers = workers.select { |worker| Array(worker[:queues]).include?(GenerateExportJob.queue_name) }

    expect(GenerateExportJob.queue_name).to eq("exports")
    expect(export_workers.map { |worker| Array(worker[:queues]) }).to eq([ [ "exports" ] ])
  end
end

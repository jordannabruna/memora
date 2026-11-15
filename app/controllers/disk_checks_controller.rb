require "open3"

# Temporary. Reports, in production, how much ephemeral disk and memory the Render instance has,
# to decide how sc-276 builds the export package: in a temporary file on local disk, or streamed
# to the storage service. Render doesn't document the free plan's disk size. Removed once the
# number is recorded in sc-276 and docs/kickoff.md.
class DiskChecksController < ApplicationController
  # The temporary directory's disk (total and free) and the container's memory limit, as JSON.
  def show
    render json: { tmpdir: Dir.tmpdir, disk: disk_usage(Dir.tmpdir), memory_limit: memory_limit }
  end

  private

  # Total and available bytes on the filesystem holding path, from df (POSIX output, 1K blocks).
  def disk_usage(path)
    output, status = Open3.capture2("df", "-Pk", path)
    return { error: "df failed" } unless status.success?

    _filesystem, total, _used, available = output.lines.last.split
    { total_bytes: total.to_i * 1024, available_bytes: available.to_i * 1024,
      total_human: helpers.number_to_human_size(total.to_i * 1024),
      available_human: helpers.number_to_human_size(available.to_i * 1024) }
  rescue SystemCallError => error
    { error: error.message }
  end

  # The container's memory limit from cgroups (v2, then v1), or nil when there is none to read.
  def memory_limit
    path = [ "/sys/fs/cgroup/memory.max", "/sys/fs/cgroup/memory/memory.limit_in_bytes" ].find { File.exist?(_1) }
    return unless path

    value = File.read(path).strip
    value == "max" ? value : helpers.number_to_human_size(value.to_i)
  end
end

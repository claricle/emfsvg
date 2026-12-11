# frozen_string_literal: true

require "bundler/gem_tasks"
require "rspec/core/rake_task"
require "rubocop/rake_task"

RSpec::Core::RakeTask.new(:spec)
RuboCop::RakeTask.new

task default: %i[spec rubocop]

namespace :coverage do
  desc "Count pinned corpus EMF records (requires EMF_FIXTURE_ROOT)"
  task :report do
    require "json"
    require "fileutils"
    require_relative "lib/emfsvg"
    require_relative "spec/support/parity_corpus"

    paths = Emfsvg::SpecSupport::ParityCorpus.new.source_paths
    metafiles = paths.lazy.map { |path| Emf.parse(File.binread(path)) }
    report = Emfsvg::Coverage.call(metafiles)
    destination = File.expand_path("docs/coverage/emf_records.json", __dir__)
    FileUtils.mkdir_p(File.dirname(destination))
    File.write(destination, "#{JSON.pretty_generate(report)}\n")
  end
end

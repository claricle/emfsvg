# frozen_string_literal: true

require "bundler/gem_tasks"
require "rspec/core/rake_task"
require "rubocop/rake_task"

RSpec::Core::RakeTask.new(:spec)
RuboCop::RakeTask.new

task default: %i[spec rubocop]

namespace :coverage do
  desc "Count corpus EMF records (EMF_CORPUS_DIR overrides ../emf/spec/fixtures)"
  task :report do
    require "json"
    require "fileutils"
    require_relative "lib/emfsvg"

    root = ENV.fetch("EMF_CORPUS_DIR", File.expand_path("../emf/spec/fixtures", __dir__))
    paths = Dir.glob(File.join(root, "{emf,emf-ea,simple}", "**", "*.[eE][mM][fF]"))
    abort "No corpus EMF files found under #{root}" if paths.empty?

    metafiles = paths.lazy.map { |path| Emf.parse(File.binread(path)) }
    report = Emfsvg::Coverage.call(metafiles)
    destination = File.expand_path("docs/coverage/emf_records.json", __dir__)
    FileUtils.mkdir_p(File.dirname(destination))
    File.write(destination, "#{JSON.pretty_generate(report)}\n")
  end
end

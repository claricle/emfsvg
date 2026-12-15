# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Font provider change scope" do
  it "leaves source identity qualification out of the corrupt-corpus caller spec" do
    source = File.read(File.expand_path("corrupted_resilience_spec.rb", __dir__))

    expect(source).not_to include("calibration_source_identity", "emfsvg_source_sha256", "identity.digest")
  end

  it "keeps local RSpec configuration out of the shared ignore rules" do
    rules = File.readlines(File.expand_path("../.gitignore", __dir__), chomp: true)

    expect(rules).not_to include("/.rspec-local")
  end
end

# frozen_string_literal: true

require "spec_helper"
require "yaml"
require "emfsvg/visitors"

RSpec.describe "EMF to SVG lossiness ledger" do
  let(:path) { File.expand_path("../../data/ledger/emf_to_svg.yml", __dir__) }
  let(:ledger) { YAML.safe_load_file(path) }
  let(:records) { Emf::Emr::Binary::Records }
  let(:handlers) { Emfsvg::Visitors::EmrVisitor::HANDLERS }
  let(:wire_classes) { records.constants(false).map { |name| records.const_get(name, false) }.grep(Class).uniq }
  let(:builder) { Emfsvg::SvgBuilder.new }
  let(:visitor) do
    Emfsvg::Visitors::EmrVisitor.new(
      builder, Emfsvg::DeviceContext.new, Emfsvg::ObjectTable.new,
      Emfsvg::TransformStack.new, nil, false, Emfsvg::Options.new
    )
  end

  it "lists every wire class and handler exactly once" do
    keys = Psych.parse_file(path).root.children.each_slice(2).map { |key, _entry| key.value }
    expected = (wire_classes | handlers.keys).map { |klass| klass.name.delete_prefix("#{records}::") }

    expect(keys).to match_array(expected)
  end

  it "records a target, disposition and reason for each class" do
    aggregate_failures do
      ledger.each do |name, entry|
        expect(entry).to match(
          "target" => match(/\S/),
          "status" => match(/\A(?:lossless|approximated|dropped)\z/),
          "note" => match(/\S/)
        ), "Invalid ledger entry for #{name}: #{entry.inspect}"
      end
    end
  end

  it "marks every unhandled wire class as dropped" do
    aggregate_failures do
      (wire_classes - handlers.keys).each do |klass|
        name = klass.name.delete_prefix("#{records}::")
        expect(ledger.fetch(name)).to include("status" => "dropped"), "#{name} has no visitor handler"
      end
    end
  end

  it "emits nothing for registered handlers ledgered as dropped" do
    adapter = Emf::Model::Emr::Records::WireAdapter
    aggregate_failures do
      handlers.each_key do |klass|
        name = klass.name.delete_prefix("#{records}::")
        next unless ledger.fetch(name).fetch("status") == "dropped"

        record = adapter.new(wire: klass.new)
        expect { record.accept(visitor) }
          .not_to change { builder.to_s.bytesize }, "#{name} emitted SVG despite being ledgered as dropped"
      end
    end
  end
end

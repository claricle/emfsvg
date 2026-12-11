# frozen_string_literal: true

require "spec_helper"
require "json"

RSpec.describe Emfsvg::Coverage do
  let(:records) { Emf::Emr::Binary::Records }

  def metafile(*classes)
    Emf::Model::Metafile.new(
      format: :emf, header: nil,
      records: classes.map { |klass| Emf::Model::Emr::Records::WireAdapter.build(klass) }
    )
  end

  it "counts handled and unhandled wire classes across metafiles" do
    files = [metafile(records::SaveDc, records::SaveDc, records::FlattenPath),
             metafile(records::Eof, records::FlattenPath)]

    expect(described_class.call(files)).to eq(
      "handled" => { records::Eof.name => 1, records::SaveDc.name => 2 },
      "unhandled" => { records::FlattenPath.name => 2 }
    )
  end

  it "returns empty groups for an empty corpus" do
    expect(described_class.call([])).to eq("handled" => {}, "unhandled" => {})
  end

  it "reads wire classes without materializing lazy record wires" do
    file = metafile(records::SaveDc)
    file.each { |record| expect(record).not_to receive(:wire) }

    expect(described_class.call([file]).fetch("handled")).to eq(records::SaveDc.name => 1)
  end

  it "sorts keys and produces identical JSON regardless of corpus order" do
    files = [metafile(records::SaveDc), metafile(records::Eof)]
    report = described_class.call(files)

    expect(report.keys).to eq(report.keys.sort)
    expect(report.fetch("handled").keys).to eq(report.fetch("handled").keys.sort)
    expect(JSON.generate(report)).to eq(JSON.generate(described_class.call(files.reverse)))
  end
end

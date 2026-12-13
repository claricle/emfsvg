# frozen_string_literal: true

require "spec_helper"
require "rexml/document"

RSpec.describe "SvgBuilder seeded XML properties" do
  let(:header_bytes) do
    bytes = Emfsvg::SpecSupport::FixturePath.read_fixture("image1.emf")
    bytes.byteslice(0, bytes.unpack1("@4V"))
  end

  # Local RNGs make every failure reproducible independently of RSpec's seed.
  random = Random.new(0x5A6B2026)
  alphabet = ["a", "Z", "0", " ", "&", "<", ">", '"', "'", "]]> came after &amp;",
              "\t", "\n", "\r", "é", "中", "😀", "\uD7FF", "\uE000", "\uFFFD"]
  hostile = (0..31).map(&:chr) + ["\uFFFE", "\uFFFF", "\xED\xA0\x80".b, "\xFF".b]
  prefixes = [nil, "", "svg", "xml", "xmlns", "x:y", "1svg", "a b", 'x"/><evil/>', "<&", "é", "\0"]

  500.times do |index|
    valid = Array.new(random.rand(1..40)) { alphabet.sample(random: random) }.join
    invalid = valid.b + hostile[index % hostile.length].b
    prefix = index < prefixes.length ? prefixes[index] : "#{prefixes.sample(random: random)}#{valid}"
    # Surrogates are separated by ASCII so none can accidentally form a pair.
    units = [random.rand(0xD800..0xDBFF), 65, random.rand(0xDC00..0xDFFF), 66]
    suffix = Array.new(random.rand(1..20)) { [38, 60, 62, 34, 39, 0x00E9, 0x4E2D].sample(random: random) }
    units += suffix

    it "round-trips legal text and attributes (seed 0x5A6B2026, case #{index})" do
      root = parse_builder(valid)
      expect(root.text).to eq(valid.gsub(/\r\n?/, "\n"))
      expect(root.attributes["data"]).to eq(valid.gsub(/\r\n?/, "\n"))
    end

    it "emits legal XML for hostile text and attributes (seed 0x5A6B2026, case #{index})" do
      root = parse_builder(invalid)
      expect(root.text).not_to be_empty
      expect(root.attributes["data"]).not_to be_empty
    end

    it "renders lone UTF-16 surrogates with namespace #{prefix.inspect} (case #{index})" do
      svg = Emfsvg.to_svg(text_metafile(units), namespace: prefix)
      root = parse_svg(svg)
      expect(root.namespace).to eq("http://www.w3.org/2000/svg")
      expect(root.get_elements(".//text").map(&:text).join).to eq("?A?B#{suffix.pack('U*')}")
    end
  end

  ["\u0001", "]]><injected/>", "\uFFFE"].each do |text|
    it "emits well-formed ExtTextOut CDATA for #{text.inspect}" do
      pending "ExtTextOut emits raw CDATA in emr_visitor.rb; fixing that path is outside this card's file scope"
      root = parse_svg(Emfsvg.to_svg(text_metafile(text.encode("UTF-16LE").unpack("v*"))))
      expect(root.get_elements(".//text").map(&:text).join).to eq(text)
    end
  end

  def parse_builder(value)
    builder = Emfsvg::SvgBuilder.new
    builder.tag("text", { "data" => value }) { builder.text(value) }
    parse_svg(builder.to_s)
  end

  def parse_svg(svg)
    # REXML does not reject every forbidden character inside CDATA.
    utf8 = svg.dup.force_encoding(Encoding::UTF_8)
    expect(utf8).to be_valid_encoding
    expect(utf8.codepoints).to all(satisfy do |point|
      [9, 10, 13].include?(point) || (0x20..0xD7FF).cover?(point) ||
        (0xE000..0xFFFD).cover?(point) || (0x10000..0x10FFFF).cover?(point)
    end)
    REXML::Document.new(utf8).root.tap { |root| expect(root).not_to be_nil }
  end

  def text_metafile(units)
    text = units.pack("v*")
    size = (76 + text.bytesize + 3) / 4 * 4
    record = [84, size, 0, 0, 10, 10, 1].pack("V2l<4V") + [1.0, 1.0].pack("e2") +
             [0, 0, units.length, 76, 0, 0, 0, 10, 10, 0].pack("l<2V3l<4V") + text
    record << ("\0" * (size - record.bytesize))
    bytes = header_bytes + record + [14, 20, 0, 0, 20].pack("V*")
    bytes[48, 8] = [bytes.bytesize, 3].pack("V2")
    Emf.parse(bytes)
  end
end

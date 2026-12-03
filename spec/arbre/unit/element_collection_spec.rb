# frozen_string_literal: true
require 'spec_helper'

RSpec.describe Arbre::ElementCollection do
  let(:first) { Arbre::HTML::Span.new }
  let(:second) { Arbre::HTML::Span.new }
  let(:collection) { described_class.new([first, second]) }

  it "returns a collection when subtracting" do
    result = collection - [first]
    expect(result).to be_an_instance_of(described_class)
    expect(result).to eq([second])
  end

  it "returns a collection when intersecting" do
    result = collection & [second]
    expect(result).to be_an_instance_of(described_class)
    expect(result).to eq([second])
  end

  it "renders the elements as an html safe string" do
    first.content = "<one>"
    html = collection.to_s
    expect(html).to eq("<span>&lt;one&gt;</span>\n<span></span>\n")
    expect(html).to be_html_safe
  end

  describe "#to_s with a single element" do
    it "returns an html safe copy of the element's String" do
      html = "<b>".html_safe
      allow(first).to receive(:to_s).and_return(html)

      result = described_class.new([first]).to_s

      expect(result).to eq("<b>")
      expect(result).to be_an_instance_of(ActiveSupport::SafeBuffer)
      expect(result).not_to equal(html)
    end

    [[nil, ""], [:draft, "draft"], [7, "7"]].each do |returned, text|
      it "joins a to_s that returns #{returned.inspect}" do
        allow(first).to receive(:to_s).and_return(returned)

        result = described_class.new([first]).to_s

        expect(result).to eq(text)
        expect(result).to be_html_safe
      end
    end

    it "keeps the encoding of a binary String" do
      allow(first).to receive(:to_s).and_return("caf\xC3\xA9".b)

      expect(described_class.new([first]).to_s.encoding).to eq(Encoding::BINARY)
    end
  end

  it "renders an empty collection as an empty html safe String" do
    result = described_class.new.to_s

    expect(result).to eq("")
    expect(result).to be_html_safe
  end
end

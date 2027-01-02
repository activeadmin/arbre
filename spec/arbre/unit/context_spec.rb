# frozen_string_literal: true
require 'spec_helper'

RSpec.describe Arbre::Context do

  let(:context) do
    described_class.new do
      h1 "札幌市北区" # Add some HTML to the context
    end
  end

  it "does not increment the indent_level" do
    expect(context.indent_level).to eq(-1)
  end

  it "returns a bytesize" do
    expect(context.bytesize).to eq(25)
  end

  it "returns a length" do
    expect(context.length).to eq(25)
  end

  it "delegates missing methods to the html string" do
    expect(context).to respond_to(:index)
    expect(context.index('<')).to eq(0)
  end

  it "passes keyword arguments and blocks to the html string" do
    expect(context.each_line(chomp: true).to_a).to eq(["<h1>札幌市北区</h1>"])
    expect(context.gsub("h1") { |tag| tag.upcase }).to eq("<H1>札幌市北区</H1>\n")
  end

  it "uses a cached version of the HTML for method delegation" do
    expect(context).to receive(:to_s).once.and_return("<h1>札幌市北区</h1>")
    expect(context.index('<')).to eq(0)
    expect(context.index('<')).to eq(0)
  end

  it "does not cache the HTML while it is empty" do
    context = described_class.new
    expect(context.index('<')).to be_nil
    context.span "Added later"
    expect(context.index('<')).to eq(0)
  end

  it "symbolizes the keys of the assigns" do
    expect(described_class.new("name" => "Arbre").assigns).to eq(name: "Arbre")
  end

  it "uses empty assigns when given nil" do
    expect(described_class.new(nil).assigns).to eq({})
  end

  it "keeps the current element when setting it to nil fails" do
    expect {
      context.with_current_arbre_element(nil) {}
    }.to raise_error(ArgumentError, /Can't be in the context of nil/)
    expect(context.current_arbre_element).to be(context)
    expect(context.h2("Still building").parent).to be(context)
  end

  it "does not respond to methods the html string does not have" do
    expect(context).not_to respond_to(:not_a_string_method)
    expect { context.not_a_string_method }.to raise_error(NoMethodError, /not_a_string_method/)
  end

  context "when an error is raised in a nested block" do
    let(:context) do
      described_class.new do
        ul do
          li do
            'item one'
          end
          li do
            raise 'error talking to the db'
          end
        end
      rescue StandardError
        para 'Uh oh! DB call failed'
      end
    end

    it "properly resets the element buffer" do
      expect(context.current_arbre_element).to be(context)
      expect(context.to_s).to eq("<p>Uh oh! DB call failed</p>\n")
    end
  end
end

# frozen_string_literal: true
require 'spec_helper'

RSpec.describe Arbre::HTML::Document do
  # Insert the document into a context. Calling #build directly would add the
  # head and body to the context's current element instead of to the document.
  let(:document) { Arbre::Context.new.insert_tag(described_class) }

  describe "#document" do
    it "returns itself" do
      expect(document.document).to be(document)
    end
  end

  describe "#to_s" do
    it "renders the doctype, head and body" do
      expect(document.to_s).to eq <<~HTML
        <!DOCTYPE html><html>
          <head>
            <meta http-equiv="Content-type" content="text/html; charset=utf-8"/>
          </head>
          <body></body>
        </html>
      HTML
    end

    it "renders attributes on the html tag" do
      document = Arbre::Context.new.insert_tag(described_class, lang: "en")
      expect(document.to_s).to start_with("<!DOCTYPE html><html lang=\"en\">\n")
    end

    it "is html safe" do
      expect(document.to_s).to be_html_safe
    end
  end
end

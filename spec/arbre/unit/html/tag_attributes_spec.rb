# frozen_string_literal: true
require 'spec_helper'

RSpec.describe Arbre::HTML::Tag, "Attributes" do

  let(:tag) { described_class.new }

  describe "attributes" do

    before { tag.build id: "my_id" }

    it "has an attributes hash" do
      expect(tag.attributes).to eq({id: "my_id"})
    end

    describe "#to_s" do
      it "renders the attributes to html" do
        expect(tag.to_s).to eq "<tag id=\"my_id\"></tag>\n"
      end

      it "renders attributes that are empty but not nil" do
        tag.class_list # initializes an empty ClassList
        tag.set_attribute :foo, ''
        tag.set_attribute :bar, nil

        expect(tag.to_s).to eq "<tag id=\"my_id\" class=\"\" foo=\"\"></tag>\n"
      end

      context "with hyphenated attributes" do
        before { tag.build id: "my_id", "data-method" => "get", "data-remote" => true }

        it "renders the attributes to html" do
          expect(tag.to_s).to eq "<tag id=\"my_id\" data-method=\"get\" data-remote=\"true\"></tag>\n"
        end
      end

      context "when there is a nested attribute" do
        before { tag.build id: "my_id", data: { action: 'some_action' } }

        it "flattens the attributes when rendering to html" do
          expect(tag.to_s).to eq "<tag id=\"my_id\" data-action=\"some_action\"></tag>\n"
        end

        it "renders attributes that are empty but not nil" do
          tag.class_list # initializes an empty ClassList
          tag.set_attribute :foo, { bar: '' }
          tag.set_attribute :bar, { baz: nil }

          expect(tag.to_s).to eq "<tag id=\"my_id\" data-action=\"some_action\" class=\"\" foo-bar=\"\"></tag>\n"
        end
      end

      context "when there is a deeply nested attribute" do
        before { tag.build id: "my_id", foo: { bar: { bat: nil, baz: 'foozle' } } }

        it "flattens the attributes when rendering to html" do
          expect(tag.to_s).to eq "<tag id=\"my_id\" foo-bar-baz=\"foozle\"></tag>\n"
        end
      end

      context "when there are multiple nested attributes" do
        before { tag.build id: "my_id", foo: { bar: 'foozle1', bat: nil, baz: '' } }

        it "flattens the attributes when rendering to html" do
          expect(tag.to_s).to eq "<tag id=\"my_id\" foo-bar=\"foozle1\" foo-baz=\"\"></tag>\n"
        end
      end
    end

    it "gets an attribute value" do
      expect(tag.attr(:id)).to eq("my_id")
    end

    describe "#has_attribute?" do
      context "when the attribute exists" do
        it "returns true" do
          expect(tag.has_attribute?(:id)).to be(true)
        end
      end

      context "when the attribute does not exist" do
        it "returns false" do
          expect(tag.has_attribute?(:class)).to be(false)
        end
      end
    end

    it "removes an attribute" do
      expect(tag.attributes).to eq({id: "my_id"})
      expect(tag.remove_attribute(:id)).to eq("my_id")
      expect(tag.attributes).to eq({})
    end
  end

  describe "rendering attributes" do
    it "escapes attribute values" do
      tag.set_attribute(:class, '">bad things!')
      expect(tag.to_s).to eq "<tag class=\"&quot;&gt;bad things!\"></tag>\n"
    end

    it "escapes attribute names" do
      tag.set_attribute("<bad&", "things")
      expect(tag.to_s).to eq "<tag &lt;bad&amp;=\"things\"></tag>\n"
    end

    it "replaces characters that are not allowed in attribute names" do
      tag.set_attribute("a b\tc\nd\u0000e\u0085f\"g'h/i=j>k", "things")
      expect(tag.to_s).to eq "<tag a_b_c_d_e_f_g_h_i_j_k=\"things\"></tag>\n"
    end

    it "replaces characters that are not allowed in nested attribute names" do
      tag.build data: { "a b" => { "c=d" => "things" } }
      expect(tag.to_s).to eq "<tag data-a_b-c_d=\"things\"></tag>\n"
    end

    it "keeps attribute names that are allowed" do
      tag.build "@click" => "a", ":class" => "b", "x-on:click.prevent" => "c", "[value]" => "d", "(click)" => "e", "#ref" => "f", "café" => "g"
      expect(tag.to_s).to eq "<tag @click=\"a\" :class=\"b\" x-on:click.prevent=\"c\" [value]=\"d\" (click)=\"e\" #ref=\"f\" café=\"g\"></tag>\n"
    end

    it "replaces characters that are not allowed in attribute names with a non-UTF-8 encoding" do
      tag.set_attribute("café bar".encode(Encoding::ISO_8859_1), "things")
      expect(tag.attributes.to_s).to eq "café_bar=\"things\"".encode(Encoding::ISO_8859_1)
    end
  end

  describe Arbre::HTML::Attributes do
    let(:attributes) { described_class.new }

    it "returns a new unfrozen String from attribute_name" do
      name = "data-id".encode(Encoding::US_ASCII).freeze

      result = attributes.send(:attribute_name, name)

      expect(result).to eq("data-id")
      expect(result).to be_an_instance_of(String).and have_attributes(encoding: Encoding::US_ASCII)
      expect(result).not_to be_frozen
      expect(result).not_to equal(name)
    end

    it "returns a String from attribute_name for an html safe name" do
      result = attributes.send(:attribute_name, "data-id".html_safe)

      expect(result).to be_an_instance_of(String)
      expect(result).not_to be_html_safe
    end

    it "flattens Symbol, String and nested keys with dashes" do
      attributes.merge!(id: 1, "title" => 2, data: { a: 3, "b" => { c: 4 } }, 5 => 6)

      expect(attributes.send(:flatten_hash)).to eq("id" => 1, "title" => 2, "data-a" => 3, "data-b-c" => 4, "5" => 6)
    end

    it "renders no attributes as an empty US-ASCII String" do
      expect(attributes.to_s).to eq("").and have_attributes(encoding: Encoding::US_ASCII)
    end
  end
end

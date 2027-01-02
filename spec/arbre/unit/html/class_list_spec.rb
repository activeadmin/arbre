# frozen_string_literal: true
require 'spec_helper'

RSpec.describe Arbre::HTML::ClassList do

  describe ".build_from_string" do

    it "builds a new list from a string of classes" do
      list = described_class.build_from_string("first second")
      expect(list).to be_an_instance_of(described_class)
      expect(list.to_a).to eq(%w{first second})
    end

    it "ignores extra whitespace between classes" do
      list = described_class.build_from_string("  first\n  second ")
      expect(list.to_a).to eq(%w{first second})
    end

  end

  describe "#add" do
    it "adds each class from a string of classes" do
      list = described_class.new
      list << "first second"
      list.add "second third"
      expect(list.to_s).to eq("first second third")
    end
  end

  describe "#delete" do
    it "removes a class given as a symbol" do
      list = described_class.build_from_string("first second")
      list.delete :first
      expect(list.to_s).to eq("second")
    end

    it "removes each class from a string of classes" do
      list = described_class.build_from_string("first second third")
      list.delete "first\n  third"
      expect(list.to_s).to eq("second")
    end

    it "returns the class list" do
      list = described_class.build_from_string("first second")
      expect(list.delete(:first)).to be(list)
    end
  end

  describe "#include?" do
    it "accepts a string or a symbol" do
      list = described_class.build_from_string("first second")
      expect(list).to include("first")
      expect(list).to include(:first)
      expect(list).not_to include(:third)
    end

    it "has aliases that accept a string or a symbol" do
      list = described_class.build_from_string("first second")
      [:member?, :===].each do |method_name|
        expect(list.public_send(method_name, "first")).to be(true)
        expect(list.public_send(method_name, :first)).to be(true)
        expect(list.public_send(method_name, :third)).to be(false)
      end
    end
  end

end

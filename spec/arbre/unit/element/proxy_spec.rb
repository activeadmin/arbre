# frozen_string_literal: true
require 'spec_helper'

RSpec.describe Arbre::Element::Proxy do
  let(:element) { Arbre::HTML::Span.new }
  let(:proxy) { described_class.new(element) }

  it "delegates methods to the element" do
    element.content = "Hello"
    expect(proxy.to_s).to eq("<span>Hello</span>\n")
  end

  it "passes arguments and blocks to the element" do
    proxy.set_attribute(:title, "Hello")
    expect(element.get_attribute(:title)).to eq("Hello")
    expect { |block| proxy.each(&block) }.to yield_with_args("<span title=\"Hello\"></span>\n")
  end

  it "is equal to the element" do
    expect(proxy == element).to be(true)
    expect(proxy.equal?(element)).to be(true)
  end

  it "responds to methods of the element" do
    expect(proxy.respond_to?(:add_class)).to be(true)
  end

  it "does not respond to methods the element does not have" do
    expect(proxy.respond_to?(:not_an_element_method)).to be(false)
  end

  it "passes keyword arguments to the element" do
    element.define_singleton_method(:highlight) { |color:| add_class(color) }
    proxy.highlight(color: "yellow")
    expect(element.class_names).to eq("yellow")
  end

  # Responding to to_ary would make Array#flatten recurse into the element
  it "does not respond to to_ary" do
    expect(proxy).not_to respond_to(:to_ary)
    expect(proxy).not_to respond_to("to_ary")
  end

  it "raises a NoMethodError for to_ary" do
    expect { proxy.to_ary }.to raise_error(NoMethodError, /to_ary/)
  end
end

# frozen_string_literal: true
require 'spec_helper'

RSpec.describe Arbre, "rendering through overridable hooks" do
  describe "objects with an unusual to_s" do
    let(:record) do
      Struct.new(:label) do
        def to_s
          label
        end
      end
    end

    [[nil, ""], [:draft, "draft"], [7, "7"], [1.5, "1.5"]].each do |returned, text|
      it "renders a to_s that returns #{returned.inspect}" do
        value = record.new(returned)

        expect(Arbre::Context.new { span value }.to_s).to eq("<span>#{text}</span>\n")
      end
    end
  end

  it "calls a redefined ERB::Util.html_escape for text" do
    allow(ERB::Util).to receive(:html_escape).and_return("replaced".html_safe)

    expect(Arbre::Context.new { span "original" }.to_s).to eq("<span>replaced</span>\n")
  end

  it "honors a frozen mixin on a nested component" do
    heading_markup = Module.new do
      def to_s
        "<h2>#{content}</h2>\n".html_safe
      end
    end.freeze
    component = Class.new(Arbre::Component) { include heading_markup }

    tree = Arbre::Context.new { section { insert_tag component, "Schedule & notes" } }

    expect(tree.to_s).to eq("<section>\n<h2>Schedule &amp; notes</h2>\n</section>\n")
  end

  it "uses a replacement method on a class that has its own method_added" do
    component = Class.new(Arbre::Component) do
      def self.method_added(name)
        @last_method_added = name
      end
    end
    tree = Arbre::Context.new { section { insert_tag component, "Original" } }

    expect(tree.to_s).to eq("<section>\n  <div>Original</div>\n</section>\n")

    component.define_method(:to_s) { "<aside>Replacement</aside>\n".html_safe }

    expect(tree.to_s).to eq("<section>\n<aside>Replacement</aside>\n</section>\n")
  end

  it "does not change modules it does not own" do
    expect { Class.new(Arbre::Component) { include Enumerable } }
      .not_to change { Enumerable.singleton_class.ancestors }
  end

  it "replaces characters that are not allowed in Symbol attribute names" do
    html = Arbre::Context.new { span "x", "a b": 1, data: { "c=d": 2, "e>f": { "g h": 3 } } }.to_s

    expect(html).to eq("<span a_b=\"1\" data-c_d=\"2\" data-e_f-g_h=\"3\">x</span>\n")
  end

  it "renders a child that adds siblings to its parent while rendering" do
    stub_const("Appender", Class.new(Arbre::HTML::Span) do
      def to_s
        parent << Arbre::HTML::TextNode.from_string("added") unless @rendered
        @rendered = true
        super
      end
    end)

    tree = Arbre::Context.new { div { insert_tag Appender, "a" } }

    expect(tree.to_s).to eq("<div>\n  <appender>a</appender>\nadded</div>\n")
  end

  it "renders a child that removes itself from its parent while rendering" do
    stub_const("Leaver", Class.new(Arbre::HTML::Span) do
      def to_s
        super.tap { parent.remove_child(self) }
      end
    end)

    tree = Arbre::Context.new { div { insert_tag Leaver, "a" } }

    expect(tree.to_s).to eq("<div>  <leaver>a</leaver>\n</div>\n")
  end
end

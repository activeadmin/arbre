# frozen_string_literal: true
require 'spec_helper'
require 'active_support/core_ext/hash/indifferent_access'

RSpec.describe Arbre, "rendering customized trees" do
  describe "nested output" do
    it "preserves indentation in a deep tree and in a subtree rendered on its own" do
      tree = Arbre::Context.new
      # Deep enough to go past a small fixed-size indentation cache.
      levels = 100
      subtree = levels.times.reduce(tree) do |parent, _|
        tree.within(parent) { tree.div }
      end
      tree.within(subtree) { tree.span "Deep & nested" }

      opening_tags = Array.new(levels) { |depth| "#{'  ' * depth}<div>\n" }
      closing_tags = Array.new(levels) { |depth| "#{'  ' * depth}</div>\n" }.reverse
      leaf = "#{'  ' * levels}<span>Deep &amp; nested</span>\n"

      expect(tree.to_s).to eq((opening_tags + [leaf] + closing_tags).join)
      expect(subtree.to_s).to eq(opening_tags.last + leaf + closing_tags.first)
    end

    it "indents children of a nested context alongside their siblings" do
      inner = Arbre::Context.new { para "Inside" }
      tree = Arbre::Context.new do
        section do |container|
          h2 "Outside"
          container.add_child(inner)
        end
      end

      expect(tree.to_s).to eq("<section>\n  <h2>Outside</h2>\n  <p>Inside</p>\n</section>\n")
    end

    it "keeps the first render intact when an element changes before the next render" do
      tree = Arbre::Context.new { section { span "Waiting" } }
      first_render = tree.to_s
      statuses = tree.find_by_tag("span")
      statuses.first.content = "Ready & packed"

      expect(tree.to_s).to eq("<section>\n  <span>Ready &amp; packed</span>\n</section>\n")
      expect(statuses.to_s).to eq("  <span>Ready &amp; packed</span>\n")
      expect(first_render).to eq("<section>\n  <span>Waiting</span>\n</section>\n")
    end

    it "indents a context rendered before it is nested" do
      status = Arbre::Context.new { span "Ready", class: "status" }
      # blank? renders and caches the HTML, as ActiveAdmin's attributes table does.
      expect(status).not_to be_blank
      expect(status.to_s).to eq("<span class=\"status\">Ready</span>\n")

      tree = Arbre::Context.new { table { tr { td status } } }

      expect(tree.to_s).to eq(<<~HTML)
        <table>
          <tr>
            <td>
              <span class="status">Ready</span>
            </td>
          </tr>
        </table>
      HTML
    end
  end

  describe "component rendering" do
    it "includes a frozen mixin in a nested component" do
      heading_markup = Module.new do
        def to_s
          "<h2>#{content}</h2>\n".html_safe
        end
      end.freeze
      component = Class.new(Arbre::Component) { include heading_markup }

      tree = Arbre::Context.new { section { insert_tag component, "Schedule & notes" } }

      expect(tree.to_s).to eq("<section>\n<h2>Schedule &amp; notes</h2>\n</section>\n")
    end

    it "uses a module method added after the tree has already rendered" do
      extension = Module.new
      component = Class.new(Arbre::Component) { include extension }
      tree = Arbre::Context.new { section { insert_tag component, "Original" } }

      expect(tree.to_s).to eq("<section>\n  <div>Original</div>\n</section>\n")

      extension.define_method(:to_s) { "<strong>#{content}</strong>\n".html_safe }

      expect(tree.to_s).to eq("<section>\n<strong>Original</strong>\n</section>\n")
    end

    it "honors an override on one element after rendering without changing its sibling" do
      first = nil
      tree = Arbre::Context.new do
        section do
          first = span "First"
          span "Second"
        end
      end

      expect(tree.to_s).to eq("<section>\n  <span>First</span>\n  <span>Second</span>\n</section>\n")

      first.singleton_class.prepend(Module.new do
        def to_s
          "<!-- first -->\n".html_safe + super
        end
      end)

      expect(tree.to_s).to eq("<section>\n<!-- first -->\n  <span>First</span>\n  <span>Second</span>\n</section>\n")
    end

    it "does not call closing_tag on a component that overrides to_s" do
      component = Class.new(Arbre::Component) do
        undef_method :closing_tag

        def to_s
          "<hr/>\n".html_safe
        end
      end

      tree = Arbre::Context.new { section { insert_tag component } }

      expect(tree.to_s).to eq("<section>\n<hr/>\n</section>\n")
    end

    it "uses a component's opening and closing tags around its rendered children" do
      component = Class.new(Arbre::Component) do
        def opening_tag
          '<fieldset class="filters">'
        end

        def closing_tag
          "</fieldset>"
        end
      end

      tree = Arbre::Context.new { section { insert_tag(component) { legend "Filter" } } }

      expect(tree.to_s).to eq(<<~HTML)
        <section>
          <fieldset class="filters">
            <legend>Filter</legend>
          </fieldset>
        </section>
      HTML
    end

    it "renders a nested component at the top level when it has no parent for indentation" do
      component = Class.new(Arbre::Component) do
        def parent?
          false
        end
      end

      tree = Arbre::Context.new { section { insert_tag component, "Unindented" } }

      expect(tree.to_s).to eq("<section>\n<div>Unindented</div>\n</section>\n")
    end
  end

  describe "document rendering" do
    it "does not call doctype on a nested document that overrides to_s" do
      document = Class.new(Arbre::HTML::Document) do
        def doctype
          raise "Doctype is not part of this fragment"
        end

        def to_s
          "<p>Document preview</p>\n".html_safe
        end
      end

      tree = Arbre::Context.new { section { insert_tag document } }

      expect(tree.to_s).to eq("<section>\n<p>Document preview</p>\n</section>\n")
    end

    it "evaluates a custom doctype once per render" do
      document = Class.new(Arbre::HTML::Document) do
        def doctype
          @renders = (@renders || 0) + 1
          "<!DOCTYPE html><!-- render #{@renders} -->".html_safe
        end
      end

      tree = Arbre::Context.new { insert_tag document }

      expect(tree.to_s).to start_with("<!DOCTYPE html><!-- render 1 --><html>\n")
      expect(tree.to_s).to start_with("<!DOCTYPE html><!-- render 2 --><html>\n")
    end

    it "renders a custom doctype returned as a plain string" do
      document = Class.new(Arbre::HTML::Document) do
        def doctype
          "<!DOCTYPE html>"
        end
      end

      rendered = document.new.to_s

      expect(rendered).to eq("<!DOCTYPE html><html></html>\n")
    end
  end

  describe "attribute and text conversion" do
    it "uses a custom attributes to_s on only the tag that defines it" do
      tree = Arbre::Context.new do
        first = span "First", title: "unused"
        first.attributes.define_singleton_method(:to_s) { 'data-source="custom"' }
        span "Second", title: "regular"
      end

      expect(tree.to_s).to eq(<<~HTML)
        <span data-source="custom">First</span>
        <span title="regular">Second</span>
      HTML
    end

    it "flattens nested data attributes from a hash with indifferent access" do
      data = { controller: "sortable", sort: { url: "/deliveries?a=1&b=2" } }.with_indifferent_access

      tree = Arbre::Context.new { div data: data }

      expect(tree.to_s).to eq("<div data-controller=\"sortable\" data-sort-url=\"/deliveries?a=1&amp;b=2\"></div>\n")
    end

    it "keeps the last value when two attributes flatten to the same name" do
      tree = Arbre::Context.new do
        button "Move", "data-sort-url": "/old", data: { sort: { url: "/new?a=1&b=2" } }
      end

      expect(tree.to_s).to eq("<button data-sort-url=\"/new?a=1&amp;b=2\">Move</button>\n")
    end

    it "escapes an object's display value in text and attributes" do
      record = Struct.new(:to_s).new("Marché <Nord>")

      tree = Arbre::Context.new { span record, title: record }
      html = tree.to_s

      expect(html).to eq("<span title=\"Marché &lt;Nord&gt;\">Marché &lt;Nord&gt;</span>\n")
      expect(html).to be_html_safe
      expect(tree.children.first.to_s).to be_html_safe
    end

    it "renders attributes changed after the first render" do
      tree = Arbre::Context.new { span "Waiting", class: "status" }
      expect(tree.to_s).to eq("<span class=\"status\">Waiting</span>\n")

      status = tree.children.first
      status.add_class("ready")
      status.set_attribute(:title, "Packed & sent")

      expect(tree.to_s).to eq("<span class=\"status ready\" title=\"Packed &amp; sent\">Waiting</span>\n")
    end

    it "converts text when it renders, not when it is added" do
      label = Struct.new(:to_s).new("Draft")
      tree = Arbre::Context.new { span label }

      label.to_s = "Ready & packed"
      expect(tree.to_s).to eq("<span>Ready &amp; packed</span>\n")

      label.to_s = "Sent"
      expect(tree.to_s).to eq("<span>Sent</span>\n")
    end

    [[nil, ""], [:draft, "draft"], [7, "7"], [1.5, "1.5"]].each do |value, text|
      it "renders an object whose to_s returns #{value.inspect}" do
        record = Struct.new(:to_s).new(value)

        expect(Arbre::Context.new { span record }.to_s).to eq("<span>#{text}</span>\n")
      end
    end

    it "discards the text content of a self-closing tag without changing the output encoding" do
      text = "☃".encode(Encoding::UTF_16LE).html_safe
      tree = Arbre::Context.new do
        div do
          input text, type: "text"
          span "After"
        end
      end

      html = tree.to_s

      expect(html).to eq("<div>\n  <input type=\"text\"/>\n  <span>After</span>\n</div>\n")
      expect(html.encoding).to eq(Encoding::UTF_8)
    end
  end
end

# frozen_string_literal: true
require 'spec_helper'

RSpec.describe Arbre do

  let(:helpers) { nil }
  let(:assigns) { {} }

  it "renders a single element" do
    expect(arbre {
      span "Hello World"
    }.to_s).to eq("<span>Hello World</span>\n")
  end

  it "renders a child element" do
    expect(arbre {
      span do
        span "Hello World"
      end
    }.to_s).to eq <<~HTML
      <span>
        <span>Hello World</span>
      </span>
    HTML
  end

  it "renders text next to a child element" do
    expect(arbre {
      para do
        text_node "Hello"
        strong "World"
      end
    }.to_s).to eq("<p>\nHello  <strong>World</strong>\n</p>\n")
  end

  it "renders an unordered list" do
    expect(arbre {
      ul do
        li "First"
        li "Second"
        li "Third"
      end
    }.to_s).to eq <<~HTML
      <ul>
        <li>First</li>
        <li>Second</li>
        <li>Third</li>
      </ul>
    HTML
  end

  it "allows local variables inside the tags" do
    expect(arbre {
      first = "First"
      second = "Second"
      ul do
        li first
        li second
      end
    }.to_s).to eq <<~HTML
      <ul>
        <li>First</li>
        <li>Second</li>
      </ul>
    HTML
  end

  it "adds children and nested" do
    expect(arbre {
      div do
        ul
        li do
          li
        end
      end
    }.to_s).to eq <<~HTML
      <div>
        <ul></ul>
        <li>
          <li></li>
        </li>
      </div>
    HTML
  end

  it "passes the element in to the block if asked for" do
    expect(arbre {
      div do |d|
        d.ul do
          li
        end
      end
    }.to_s).to eq <<~HTML
      <div>
        <ul>
          <li></li>
        </ul>
      </div>
    HTML
  end

  it "moves content tags between parents" do
    expect(arbre {
      div do
        span(ul(li))
      end
    }.to_s).to eq <<~HTML
      <div>
        <span>
          <ul>
            <li></li>
          </ul>
        </span>
      </div>
    HTML
  end

  it "adds content to the parent if the element is passed into block" do
    expect(arbre {
      div do |d|
        d.id = "my-tag"
        ul do
          li
        end
      end
    }.to_s).to eq <<~HTML
      <div id="my-tag">
        <ul>
          <li></li>
        </ul>
      </div>
    HTML
  end

  it "calls methods missing from the context on the current element" do
    expect(arbre {
      div do
        add_class "from-block"
        span "child"
      end
    }.to_s).to eq <<~HTML
      <div class="from-block">
        <span>child</span>
      </div>
    HTML
  end

  it "has the parent set on it" do
    list, item = nil
    arbre {
      list = ul do
        li "Hello"
        item = li "World"
      end
    }
    expect(item.parent).to eq list
  end

  it "sets a string content return value with no children" do
    expect(arbre {
      li do
        "Hello World"
      end
    }.to_s).to eq <<~HTML
      <li>Hello World</li>
    HTML
  end

  it "ignores a string return value when there are children" do
    expect(arbre {
      li do
        span "Child"
        "Ignored"
      end
    }.to_s).to eq <<~HTML
      <li>
        <span>Child</span>
      </li>
    HTML
  end

  it "ignores an element return value that has another parent" do
    expect(arbre {
      item = nil
      ul { item = li "Hello" }
      div { item }
    }.to_s).to eq <<~HTML
      <ul>
        <li>Hello</li>
      </ul>
      <div></div>
    HTML
  end

  it "turns string return values into text nodes" do
    node = nil
    arbre {
      list = li do
        "Hello World"
      end
      node = list.children.first
    }
    expect(node).to be_a described_class::HTML::TextNode
  end

  it "does not render blank arrays" do
    expect(arbre {
      tbody do
        []
      end
    }.to_s).to eq <<~HTML
      <tbody></tbody>
    HTML
  end

  describe "self-closing nodes" do

    it "does not self-close script tags" do
      expect(arbre {
        script type: 'text/javascript'
      }.to_s).to eq("<script type=\"text/javascript\"></script>\n")
    end

    it "self-closes meta tags" do
      expect(arbre {
        meta content: "text/html; charset=utf-8"
      }.to_s).to eq("<meta content=\"text/html; charset=utf-8\"/>\n")
    end

    it "self-closes link tags" do
      expect(arbre {
        link rel: "stylesheet"
      }.to_s).to eq("<link rel=\"stylesheet\"/>\n")
    end

    # Tags are listed here, rather than read from the library, so that removing
    # an element or changing how it closes fails.
    %i[
      area base br col embed hr img input keygen link menuitem meta param source track wbr
    ].each do |tag|
      it "self-closes #{tag} tags" do
        expect(arbre {
          send(tag)
        }.to_s).to eq("<#{tag}/>\n")
      end
    end

    %i[
      a abbr address article aside audio b bdi bdo blockquote body button canvas caption cite code
      colgroup command data datalist dd del details dfn dialog div dl dt em fieldset figcaption
      figure footer form h1 h2 h3 h4 h5 h6 head header hgroup html i iframe ins kbd label legend li
      main map mark menu meter nav noscript object ol optgroup option output picture pre progress q
      rp rt ruby s samp script search section select slot small span strong style sub summary sup svg
      table tbody td template textarea tfoot th thead time title tr u ul var video
    ].each do |tag|
      it "does not self-close #{tag} tags" do
        expect(arbre {
          send(tag)
        }.to_s).to eq("<#{tag}></#{tag}>\n")
      end
    end

    it "builds p tags with para" do
      expect(arbre {
        para "Hello World"
      }.to_s).to eq("<p>Hello World</p>\n")
    end

  end

  describe "html safe" do

    it "escapes the contents" do
      expect(arbre {
        span("<br />")
      }.to_s).to eq <<~HTML
        <span>&lt;br /&gt;</span>
      HTML
    end

    it "returns html safe strings" do
      expect(arbre {
        span("<br />")
      }.to_s).to be_html_safe
    end

    it "does not escape html passed in" do
      expect(arbre {
        span(span("<br />"))
      }.to_s).to eq <<~HTML
        <span>
          <span>&lt;br /&gt;</span>
        </span>
      HTML
    end

    it "escapes string contents when passed in block" do
      expect(arbre {
        span {
          span {
            "<br />"
          }
        }
      }.to_s).to eq <<~HTML
        <span>
          <span>&lt;br /&gt;</span>
        </span>
      HTML
    end

    it "does not escape html safe contents returned from a block" do
      expect(arbre {
        script { "if (1 < 2) {}".html_safe }
      }.to_s).to eq("<script>if (1 < 2) {}</script>\n")
    end

    it "escapes the contents of attributes" do
      expect(arbre {
        span(class: "<br />")
      }.to_s).to eq <<~HTML
        <span class="&lt;br /&gt;"></span>
      HTML
    end

  end

end

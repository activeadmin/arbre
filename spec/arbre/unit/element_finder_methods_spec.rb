# frozen_string_literal: true
require 'spec_helper'

RSpec.describe Arbre::Element, "Finder Methods" do
  let(:assigns) { {} }
  let(:helpers) { nil }

  describe "finding elements by tag name" do

    it "returns an empty collection when no elements match" do
      html = arbre do
        div
      end
      elements = html.get_elements_by_tag_name("li")
      expect(elements).to be_an_instance_of(Arbre::ElementCollection)
      expect(elements).to be_empty
    end

    it "returns a child element" do
      html = arbre do
        ul
        li
        ul
      end
      expect(html.get_elements_by_tag_name("li")).to eq([html.children[1]])
    end

    it "returns multiple child elements" do
      html = arbre do
        ul
        li
        ul
        li
      end
      expect(html.get_elements_by_tag_name("li")).to eq([html.children[1], html.children[3]])
    end

    it "returns children's child elements in document order" do
      html = arbre do
        ul
        li do
          li
        end
        li
      end
      _, parent, last = html.children
      expect(html.get_elements_by_tag_name("li")).to eq([parent, parent.children.first, last])
    end

    it "is aliased as find_by_tag" do
      html = arbre do
        ul
        li
      end
      expect(html.find_by_tag("li")).to eq([html.children[1]])
    end

    it "accepts a symbol" do
      html = arbre do
        ul
        li
      end
      elements = html.get_elements_by_tag_name(:li)
      expect(elements.size).to eq(1)
      expect(elements[0]).to be_instance_of(Arbre::HTML::Li)
    end

    it "finds elements with a symbol tag name" do
      component = Class.new(Arbre::Component) do
        def tag_name
          :section
        end
      end
      html = arbre { insert_tag component }
      expect(html.get_elements_by_tag_name(:section).size).to eq(1)
      expect(html.get_elements_by_tag_name("section").size).to eq(1)
    end
  end

  #TODO: describe "finding an element by id"

  describe "finding an element by a class name" do

    it "returns an empty collection when no elements match" do
      html = arbre do
        div
      end
      elements = html.get_elements_by_class_name("my_class")
      expect(elements).to be_an_instance_of(Arbre::ElementCollection)
      expect(elements).to be_empty
    end

    it "allows text nodes on tree" do
      html = arbre do
        text_node "text"
        div class: "my_class"
      end
      expect(html.get_elements_by_class_name("my_class")).to eq([html.children[1]])
    end

    it "returns a child element" do
      html = arbre do
        div class: "some_class"
        div class: "my_class"
      end
      expect(html.get_elements_by_class_name("my_class")).to eq([html.children[1]])
    end

    it "returns multiple child elements" do
      html = arbre do
        div class: "some_class"
        div class: "my_class"
        div class: "my_class"
      end
      expect(html.get_elements_by_class_name("my_class")).to eq([html.children[1], html.children[2]])
    end

    it "returns elements that match one of several classes" do
      html = arbre do
        div class: "some_class this_class"
        div class: "some_class"
        div class: "other_class"
      end
      expect(html.get_elements_by_class_name("this_class")).to eq([html.children[0]])
    end

    it "does not return elements that only match part of a class" do
      html = arbre do
        div class: "my_class_name"
        div class: "not_my_class"
      end
      expect(html.get_elements_by_class_name("my_class")).to be_empty
    end

    it "returns children's child elements in document order" do
      html = arbre do
        div class: "some_class" do
          div class: "my_class" do
            div class: "my_class"
          end
        end
        div class: "my_class"
      end
      parent = html.children.first.children.first
      expect(html.get_elements_by_class_name("my_class")).to eq([parent, parent.children.first, html.children[1]])
    end

    it "is aliased as find_by_class" do
      html = arbre do
        div
        div class: "my_class"
      end
      expect(html.find_by_class("my_class")).to eq([html.children[1]])
    end

    it "accepts a symbol" do
      html = arbre do
        div class: "some_class"
        div class: "my_class"
      end
      elements = html.get_elements_by_class_name(:my_class)
      expect(elements.size).to eq(1)
      expect(elements[0]).to be_instance_of(Arbre::HTML::Div)
    end

  end
end

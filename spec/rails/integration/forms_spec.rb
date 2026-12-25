# frozen_string_literal: true
require 'rails/rails_spec_helper'
require 'active_model'

RSpec.describe "Forms" do

  let(:assigns) { {} }
  let(:helpers) { mock_action_view }
  let(:html) { form.to_s }
  let(:person_class) do
    Class.new do
      extend ActiveModel::Naming

      attr_accessor :name

      def persisted?
        false
      end

      def to_key
        []
      end
    end
  end

  before do
    stub_const("MockPerson", person_class)
  end

  describe "building a simple form for" do

    let(:form) do
      arbre do
        form_for MockPerson.new, url: "/" do |f|
          f.label :name
          f.text_field :name
        end
      end
    end

    it "builds a form" do
      expect(html).to have_css("form")
    end

    it "includes the hidden authenticity token" do
      expect(html).to have_field("authenticity_token", type: :hidden, with: "AUTH_TOKEN")
    end

    it "creates a label" do
      expect(html).to have_css("form label[for=mock_person_name]")
    end

    it "creates a text field" do
      expect(html).to have_css("form input[type=text]")
    end

  end

  describe "building a form with blocks and keyword arguments" do

    let(:form) do
      arbre do
        form_for MockPerson.new, url: "/" do |f|
          f.label(:name) { "Your name" }
          f.select(:name) { "<option>Ann</option>".html_safe }
          f.fields(:address, model: MockPerson.new) { |address| address.text_field(:name) }
        end
      end
    end

    it "passes the block to label" do
      expect(html).to have_css("label[for=mock_person_name]", text: "Your name")
    end

    it "passes the block to select" do
      expect(html).to have_css("select > option", text: "Ann")
    end

    it "passes the keyword arguments" do
      expect(html).to have_field("mock_person[address][name]")
    end

  end

  describe "calling form builder methods named like a tag" do

    let(:form) do
      arbre do
        form_for MockPerson.new, url: "/" do |f|
          f.textarea :name, rows: 3 if f.form_builder.respond_to?(:textarea)
          textarea "Notes", name: "notes"
        end
      end
    end

    # FormBuilder#textarea is new in Rails 8.0
    it "builds the field with the form builder", if: ActionView::Helpers::FormBuilder.method_defined?(:textarea) do
      expect(html).to have_css("textarea[name='mock_person[name]'][rows='3']")
    end

    it "returns the record passed to form_for" do
      person = MockPerson.new
      returned = nil

      arbre do
        form_for person, url: "/" do |f|
          returned = f.object
        end
      end

      expect(returned).to equal(person)
    end

    it "keeps the tag when called without the form builder" do
      expect(html).to have_css("textarea[name=notes]", text: "Notes")
    end

  end

  describe "building a form with fields for" do

    let(:form) do
      arbre do
        form_for MockPerson.new, url: "/" do |f|
          f.label :name
          f.text_field :name
          f.fields_for :permission do |pf|
            pf.label :admin
            pf.check_box :admin
          end
        end
      end
    end

    it "renders nested label" do
      expect(html).to have_css("form label[for=mock_person_permission_admin]", text: "Admin")
    end

    it "renders nested input" do
      expect(html).to have_css("form input[type=checkbox][name='mock_person[permission][admin]']")
    end

    it "does not render a div for the proxy" do
      expect(html).to have_no_css("form div.fields_for_proxy")
    end

  end

  describe "forms with other elements" do
    let(:form) do
      arbre do
        form_for MockPerson.new, url: "/" do |f|

          div do
            f.label :name
            f.text_field :name
          end

          para do
            f.label :name
            f.text_field :name
          end

          div class: "permissions" do
            f.fields_for :permission do |pf|
              div class: "permissions_label" do
                pf.label :admin
              end
              pf.check_box :admin
            end
          end

        end
      end
    end

    it "nests elements" do
      expect(html).to have_css("form > p > label")
    end

    it "nests elements within fields for" do
      expect(html).to have_css("form > div.permissions > div.permissions_label label")
    end
  end

  describe "building a select" do
    let(:form) do
      arbre do
        form_for MockPerson.new, url: "/" do |f|
          f.select :name, ["Alice", "Bob"]
        end
      end
    end

    it "proxies select to the form builder" do
      expect(html).to have_select("mock_person[name]", options: ["Alice", "Bob"])
    end
  end

  describe "the form builder proxy" do
    let(:proxy) do
      proxy = nil
      arbre do
        form_for MockPerson.new, url: "/" do |f|
          proxy = f
        end
      end
      proxy
    end

    it "responds to form builder methods" do
      expect(proxy).to respond_to(:text_field)
    end

    it "does not respond to methods unknown to the form builder" do
      expect(proxy).not_to respond_to(:not_a_form_builder_method)
    end

    it "raises a NoMethodError for methods unknown to the form builder" do
      expect { proxy.not_a_form_builder_method }.to raise_error(NoMethodError, /not_a_form_builder_method/)
    end
  end

end

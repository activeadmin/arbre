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

      attr_accessor :id, :name, :tasks

      def tasks_attributes=(attributes)
      end

      def persisted?
        !id.nil?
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

  describe "building a form with fields for a collection" do
    let(:assigns) do
      tasks = ["Buy milk", "Call Ann"].map.with_index(1) do |name, id|
        MockPerson.new.tap { |task| task.name = name; task.id = id }
      end

      { person: MockPerson.new.tap { |person| person.tasks = tasks } }
    end

    let(:form) do
      arbre do
        form_for person, url: "/" do |f|
          ul do
            f.fields_for :tasks do |tf|
              li { tf.text_field :name }
            end
          end
        end
      end
    end

    it "renders the block for each record" do
      expect(html).to have_css("form > ul > li", count: 2)
      expect(html).to have_field("mock_person[tasks_attributes][0][name]", with: "Buy milk")
      expect(html).to have_field("mock_person[tasks_attributes][1][name]", with: "Call Ann")
    end

    it "includes the hidden id of each record" do
      expect(html).to have_field("mock_person[tasks_attributes][0][id]", type: :hidden, with: "1")
      expect(html).to have_field("mock_person[tasks_attributes][1][id]", type: :hidden, with: "2")
    end
  end

  describe "building a form with nested fields for a collection" do
    let(:assigns) do
      subtasks = [1, 2].map { |id| MockPerson.new.tap { |subtask| subtask.id = id } }
      task = MockPerson.new.tap { |record| record.id = 3; record.tasks = subtasks }

      { person: MockPerson.new.tap { |person| person.tasks = [task] } }
    end

    let(:form) do
      arbre do
        form_for person, url: "/" do |f|
          f.fields_for :tasks do |tf|
            tf.fields_for :tasks do |sf|
              li do
                sf.label :name
                sf.text_field :name
              end
            end
          end
        end
      end
    end

    it "renders every field and the hidden id of each nested record" do
      2.times do |index|
        prefix = "mock_person[tasks_attributes][0][tasks_attributes][#{index}]"

        expect(html).to have_field("#{prefix}[name]")
        expect(html).to have_field("#{prefix}[id]", type: :hidden, with: (index + 1).to_s)
      end
      expect(html).to have_css("li > label", count: 2)
    end
  end

  describe "building a form with a builder that takes keyword arguments in fields_for" do
    let(:form) do
      builder = Class.new(ActionView::Helpers::FormBuilder) do
        def fields_for(name, prefix:, &)
          super("#{prefix}_#{name}", &)
        end
      end

      arbre do
        form_for MockPerson.new, url: "/", builder: builder do |f|
          f.fields_for :tasks, prefix: :open do |tf|
            tf.fields_for :notes, prefix: :new do |nf|
              nf.text_field :name
            end
          end
        end
      end
    end

    it "passes the keyword arguments on every level" do
      expect(html).to have_field("mock_person[open_tasks][new_notes][name]")
    end
  end

  describe "building a form with a file field" do
    let(:form) do
      arbre do
        form_for MockPerson.new, url: "/" do |f|
          f.file_field :name
        end
      end
    end

    it "sets the encoding of the form to multipart" do
      expect(html).to have_css("form[enctype='multipart/form-data']")
    end
  end

  describe "building a form with fields for a single record" do
    let(:form) do
      arbre do
        form_for person, url: "/" do |f|
          f.fields_for :tasks do |tf|
            tf.text_field :name
          end
        end
      end
    end

    context "when the record is persisted" do
      let(:assigns) do
        task = MockPerson.new.tap { |record| record.id = 1 }
        { person: MockPerson.new.tap { |person| person.tasks = task } }
      end

      it "includes the hidden id of the record" do
        expect(html).to have_field("mock_person[tasks_attributes][name]")
        expect(html).to have_field("mock_person[tasks_attributes][id]", type: :hidden, with: "1")
      end
    end

    context "when the record is nil" do
      let(:assigns) { { person: MockPerson.new } }

      it "renders no fields" do
        expect(html).to have_css("form")
        expect(html).to have_no_field("mock_person[tasks_attributes][name]")
      end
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

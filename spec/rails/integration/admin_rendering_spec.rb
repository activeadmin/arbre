# frozen_string_literal: true
require 'rails/rails_spec_helper'

RSpec.describe "Rendering admin pages with Arbre", type: :request do
  # ActiveAdmin panels direct their children into a separate body.
  let(:panel_component) do
    Class.new(Arbre::Component) do
      def build(title)
        super(class: "panel")
        h2 title
        @body = div(class: "panel-body")
      end

      def add_child(child)
        @body ? @body.add_child(child) : super
      end

      # Arbre only appends a block's return value to an element without
      # children, so ignore the heading and report on the body.
      def children?
        @body.children?
      end
    end
  end

  let(:frame_component) do
    Class.new(Arbre::Component) do
      def tag_name
        "turbo-frame"
      end
    end
  end

  # ActiveAdmin wraps form actions around the rendered children in #to_s.
  let(:form_actions_component) do
    Class.new(Arbre::Rails::Forms::FormBuilderProxy) do
      def to_s
        '<fieldset class="actions"><ol>'.html_safe + children.to_s + '</ol></fieldset>'.html_safe
      end
    end
  end

  let(:controller_class) do
    Class.new(ActionController::Base) do
      append_view_path File.expand_path("../templates", __dir__)

      helper do
        # ActiveAdmin exposes its Arbre form builder to ERB this way.
        def comment_form(&block)
          Arbre::Context.new({}, self) do
            form_for :comment, url: "/comments", &block
          end.content
        end

        # ActiveAdmin also builds status tags in a separate Arbre context.
        def delivery_status(label)
          Arbre::Context.new { span label, class: "status" }
        end
      end

      def index
        @deliveries = params[:empty] ? [] : [
          { id: 1, name: "Marché <Nord>", status: "Ready", count: 12 },
          { id: 2, name: "East & West", status: "Waiting", count: 3 }
        ]
        render "admin_rendering/index", layout: "admin_rendering/layout"
      end

      def show
        render "admin_rendering/show", locals: { depot: "Marché <Nord>", count: 12 }
      end

      def edit
        render "admin_rendering/edit", locals: { name: 'Marché <Nord> & "East"' }
      end

      def comments
        render "admin_rendering/comments", locals: { note: "Leave at <North> & ring" }
      end
    end
  end

  let(:app) do
    controller = controller_class
    ActionDispatch::Routing::RouteSet.new.tap do |routes|
      routes.draw do
        get "/deliveries", to: controller.action(:index)
        get "/deliveries/1", to: controller.action(:show)
        get "/deliveries/1/edit", to: controller.action(:edit)
        get "/comments", to: controller.action(:comments)
      end
    end
  end

  before do
    stub_const("AdminRenderingController", controller_class)
    stub_const("DeliveryPanel", panel_component)
    stub_const("DeliveryFrame", frame_component)
    stub_const("DeliveryFormActions", form_actions_component)
  end

  it "renders a table built across partials inside an ERB layout" do
    get "/deliveries"

    expect(response).to be_successful
    expect(response.body).to eq(<<~HTML)
      <!DOCTYPE html>
      <main id="admin">
      <div class="panel">
        <h2>Deliveries</h2>
        <div class="panel-body">
          <table class="deliveries">
            <thead>
              <tr>
                <th>Depot</th>
                <th>Baskets</th>
              </tr>
            </thead>
            <tbody data-controller="sortable">
              <tr id="delivery_1" data-sort-url="/deliveries/1?move=up&amp;source=admin" data-sort-enabled="true">
                <td><a href="/deliveries/1/edit">Marché &lt;Nord&gt;</a> <span class="status">Ready</span></td>
                <td>
                  <strong>12</strong>
                </td>
              </tr>
              <tr id="delivery_2" data-sort-url="/deliveries/2?move=up&amp;source=admin" data-sort-enabled="true">
                <td><a href="/deliveries/2/edit">East &amp; West</a> <span class="status">Waiting</span></td>
                <td>
                  <strong>3</strong>
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>

      </main>
    HTML
  end

  it "renders only the message inside a panel when there are no rows" do
    get "/deliveries", params: { empty: "1" }

    expect(response).to be_successful
    expect(response.body).to eq(<<~HTML)
      <!DOCTYPE html>
      <main id="admin">
      <div class="panel">
        <h2>Deliveries</h2>
        <div class="panel-body">No deliveries &amp; no changes</div>
      </div>

      </main>
    HTML
  end

  it "renders a helper's status tag and formatted text once in their own detail rows" do
    get "/deliveries/1"

    expect(response).to be_successful
    expect(response.body).to eq(<<~HTML)
      <div class="panel">
        <h2>Delivery</h2>
        <div class="panel-body">
          <table>
            <tr>
              <th>Status</th>
              <td>
                <span class="status">Ready</span>
              </td>
            </tr>
            <tr>
              <th>Summary</th>
              <td>Marché &lt;Nord&gt; / <strong>12 baskets</strong></td>
            </tr>
          </table>
        </div>
      </div>
    HTML
  end

  it "keeps Rails form fields and Arbre elements inside the same form and custom frame" do
    get "/deliveries/1/edit"

    expect(response).to be_successful
    html = response.body
    expect(html).to have_css("turbo-frame#delivery-form[data-delivery-target='frame'] > form[action='/deliveries/1'][method='post']", count: 1)
    expect(html).to have_css("form > input[name='_method'][value='patch']", visible: :all)
    expect(html).to have_css("form > fieldset > legend", exact_text: "Details & notes")
    expect(html).to have_css("form fieldset label[for='delivery_name']", exact_text: "Depot")
    expect(html).to have_field("Depot", with: 'Marché <Nord> & "East"', name: "delivery[name]")
    expect(html).to have_field("Notify", type: "checkbox", name: "delivery[preferences][notify]")
    expect(html).to have_css("form > fieldset > input#delivery_name")
    expect(html).to have_css("form > fieldset > input#delivery_preferences_notify")
    expect(html).to have_css("form > fieldset:not(.actions) + fieldset.actions")
    expect(html).to have_css("form > fieldset.actions > ol > li > button[type='submit']", exact_text: "Save", count: 1)
    expect(html).to have_button("Save", count: 1)
    expect(html).to have_css("turbo-frame > p", exact_text: "Changes affect the next delivery.")
    expect(html).to have_no_css("form div, form turbo-frame, form p")
  end

  it "embeds an Arbre form returned by a helper in an ERB page" do
    get "/comments"

    expect(response).to be_successful
    html = response.body
    expect(html).to have_css("section > h2 + form[action='/comments'][method='post'] + p", exact_text: "End of comments")
    expect(html).to have_css("form > label[for='comment_body']", exact_text: "Comment")
    expect(html).to have_field("Comment", name: "comment[body]", with: "Leave at <North> & ring", count: 1)
    expect(html).to have_css("form input[type='submit'][value='Add comment']", count: 1)
    expect(html).to include("Leave at &lt;North&gt; &amp; ring")
  end
end

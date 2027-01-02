# frozen_string_literal: true
require 'rails/rails_spec_helper'

RSpec.describe "Rendering with Arbre", type: :request do
  let(:body) { response.body }
  let(:controller_class) do
    Class.new(ActionController::Base) do
      append_view_path File.expand_path("../templates", __dir__)

      def render_empty
        render "arbre/empty"
      end

      def render_simple_page
        render "arbre/simple_page"
      end

      def render_partial
        render "arbre/page_with_partial"
      end

      def render_erb_partial
        render "arbre/page_with_erb_partial"
      end

      def render_with_instance_variable
        @my_instance_var = "From Instance Var"
        render "arbre/page_with_assignment"
      end

      def render_partial_with_instance_variable
        @my_instance_var = "From Instance Var"
        render "arbre/page_with_arb_partial_and_assignment"
      end

      def render_with_block
        render "arbre/page_with_render_with_block"
      end
    end
  end

  before do
    stub_const("TestController", controller_class)

    Rails.application.routes.draw do
      get 'test/render_empty', controller: "test"
      get 'test/render_simple_page', controller: "test"
      get 'test/render_partial', controller: "test"
      get 'test/render_erb_partial', controller: "test"
      get 'test/render_with_instance_variable', controller: "test"
      get 'test/render_partial_with_instance_variable', controller: "test"
      get 'test/render_with_block', controller: "test"
    end
  end

  after do
    Rails.application.reload_routes!
  end

  it "renders the empty template" do
    get "/test/render_empty"
    expect(response).to be_successful
    expect(body).to eq("")
  end

  it "renders a simple page" do
    get "/test/render_simple_page"
    expect(response).to be_successful
    expect(body).to eq <<~HTML
      <html>
        <head></head>
        <body>
          <h1>Hello World</h1>
          <p>Hello again!</p>
        </body>
      </html>
    HTML
  end

  it "renders an arb partial" do
    get "/test/render_partial"
    expect(response).to be_successful
    expect(body).to eq <<~HTML
      <h1>Before Partial</h1>
      <p>Hello from a partial</p>
      <h2>After Partial</h2>
    HTML
  end

  it "renders an erb (or other) partial" do
    get "/test/render_erb_partial"
    expect(response).to be_successful
    expect(body).to eq <<~HTML
      <h1>Before Partial</h1>
      <p>Hello from an erb partial</p>
      <h2>After Partial</h2>
    HTML
  end

  it "renders with instance variables" do
    get "/test/render_with_instance_variable"
    expect(response).to be_successful
    expect(body).to eq("<h1>From Instance Var</h1>\n")
  end

  it "renders an arbre partial with assignments" do
    get "/test/render_partial_with_instance_variable"
    expect(response).to be_successful
    expect(body).to eq <<~HTML
      <h1>Before Partial</h1>
      <p>Partial: From Instance Var</p>
      <h2>After Partial</h2>
    HTML
  end

  it "renders with a block" do
    get "/test/render_with_block"
    expect(response).to be_successful
    expect(body).to eq <<~HTML
      <h1>Before Render</h1>
      Hello from a render block
      <h2>After Render</h2>
    HTML
  end

end

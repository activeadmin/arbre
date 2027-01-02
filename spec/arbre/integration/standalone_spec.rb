# frozen_string_literal: true
require 'spec_helper'
require 'open3'

RSpec.describe Arbre, "without Rails" do
  # The suite always loads Rails, so load Arbre on its own in another process.
  it "renders without loading Rails" do
    script = <<~'RUBY'
      require "arbre"
      abort "Rails was loaded" if defined?(Rails)

      Post = Struct.new(:id, :title)
      print Arbre::Context.new("post" => Post.new(1, "Fish & chips")) {
        div(for: post) { h1 post.title, data: { kind: "title" } }
      }
    RUBY
    stdout, stderr, status = Open3.capture3(RbConfig.ruby, "-e", script)

    expect(status).to be_success, stderr
    expect(stdout).to eq <<~HTML
      <div id="post_1" class="post">
        <h1 data-kind="title">Fish &amp; chips</h1>
      </div>
    HTML
  end
end

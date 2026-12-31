# frozen_string_literal: true
require "spec_helper"
require "fileutils"
require "open3"
require "rubygems/package"
require "tmpdir"

RSpec.describe "Gemspec" do
  let(:root) { File.dirname(__dir__) }
  let(:output_dir) { Dir.mktmpdir }
  let(:gem_path) { File.join(output_dir, "arbre.gem") }

  after do
    FileUtils.remove_entry(output_dir)
  end

  it "builds a gem that contains the whole library" do
    stdout, stderr, status = Bundler.with_original_env do
      Open3.capture3("gem", "build", "arbre.gemspec", "--output", gem_path, chdir: root)
    end

    expect(status).to be_success, "gem build failed (#{status})\n#{stdout}\n#{stderr}"

    library_files = Dir["lib/**/*.rb", base: root]
    expect(library_files).to include("lib/arbre.rb")
    expect(Gem::Package.new(gem_path).contents).to include(*library_files)
  end
end

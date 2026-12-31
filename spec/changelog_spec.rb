# frozen_string_literal: true
require 'spec_helper'

RSpec.describe "Changelog" do
  subject(:changelog) do
    path = File.join(File.dirname(__dir__), "CHANGELOG.md")
    File.read(path)
  end

  it 'has definitions for all implicit links' do
    implicit_link_names = changelog.scan(/\[([^\]]+)\]\[\]/).flatten.uniq
    expect(implicit_link_names).not_to be_empty

    undefined_link_names = implicit_link_names.reject { |name| changelog.include?("[#{name}]: https") }
    expect(undefined_link_names).to be_empty
  end

  describe 'entry' do
    subject(:entries) { lines.grep(/^\*/) }

    let(:lines) { changelog.each_line }

    it 'does not end with a punctuation' do
      expect(entries).not_to be_empty
      expect(entries.grep(/\.$/)).to be_empty
    end
  end
end

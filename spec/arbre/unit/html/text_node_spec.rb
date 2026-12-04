# frozen_string_literal: true
require 'spec_helper'

RSpec.describe Arbre::HTML::TextNode do
  let(:text_node) { described_class.new }

  describe '#class_list' do
    subject { text_node.class_list }

    it { is_expected.to be_empty }
  end

  describe '#tag_name' do
    subject { text_node.tag_name }

    it { is_expected.to be_nil }
  end

  describe '#add_child' do
    it 'raises an error' do
      expect { text_node.add_child('child') }.to raise_error(RuntimeError, 'TextNodes do not have children')
    end
  end

  describe '.from_string' do
    it 'does not build a context' do
      allow(Arbre::Context).to receive(:new).and_call_original

      described_class.from_string('Test')

      expect(Arbre::Context).not_to have_received(:new)
    end
  end

  describe '#arbre_context' do
    it 'builds a context on first use and keeps it' do
      node = described_class.from_string('Test')

      expect(node.arbre_context).to be_a(Arbre::Context)
      expect(node.arbre_context).to equal(node.arbre_context)
    end

    it 'returns the context it was built with' do
      context = Arbre::Context.new

      expect(described_class.new(context).arbre_context).to equal(context)
    end
  end

  describe '#children' do
    it 'is empty' do
      expect(text_node.children).to be_empty
      expect(text_node.children?).to be(false)
    end

    it 'returns nil when removing a child it does not have' do
      expect(text_node.remove_child(Arbre::HTML::Div.new)).to be_nil
    end

    it 'can be read after the node is frozen' do
      node = described_class.from_string('Test').freeze

      expect(node.children).to be_empty
      expect(node.arbre_context).to be_a(Arbre::Context)
    end
  end

  describe '#content=' do
    it 'raises an error' do
      expect { text_node.content = 'other' }.to raise_error(RuntimeError, 'TextNodes do not have children')
    end
  end

  describe '#to_s' do
    it 'renders the content' do
      text_node.build('Test')
      expect(text_node.to_s).to eq 'Test'
    end

    it 'escapes html' do
      text_node.build('<br>')
      expect(text_node.to_s).to eq '&lt;br&gt;'
    end

    it 'does not escape html safe content' do
      text_node.build('<br>'.html_safe)
      expect(text_node.to_s).to eq '<br>'
    end
  end
end

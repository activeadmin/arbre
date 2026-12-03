# frozen_string_literal: true
require 'erb'

module Arbre
  module HTML

    class TextNode < Element
      builder_method :text_node

      # Builds a text node from a string
      def self.from_string(string)
        node = new
        node.build(string)
        node
      end

      # Element#initialize builds a Context when none is given, as in from_string,
      # and a child collection. A text node rarely needs either.
      def initialize(arbre_context = nil)
        @arbre_context = arbre_context
        @parent = nil
      end

      def arbre_context
        @arbre_context ||= Arbre::Context.new
      end

      def children
        @children ||= ElementCollection.new
      end

      def children?
        children.any?
      end

      def remove_child(child)
        child.parent = nil if child.respond_to?(:parent=)
        children.delete(child)
      end

      # A frozen node can no longer build them on first use.
      def freeze
        arbre_context
        children
        super
      end

      def add_child(*args)
        raise "TextNodes do not have children"
      end

      def build(string)
        @content = string
      end

      def class_list
        []
      end

      def tag_name
        nil
      end

      def to_s
        ERB::Util.html_escape(@content.to_s)
      end

      private

      def clear_children!
        children.clear
      end
    end

  end
end

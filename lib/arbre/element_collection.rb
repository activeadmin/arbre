# frozen_string_literal: true
module Arbre

  # Stores a collection of Element objects
  class ElementCollection < Array
    def +(other)
      self.class.new(super)
    end

    def -(other)
      self.class.new(super)
    end

    def &(other)
      self.class.new(super)
    end

    def to_s
      strings = collect(&:to_s)
      html = strings.first if strings.size == 1
      # Joining a single String only copies it.
      html = strings.join('') unless html.instance_of?(String) || html.instance_of?(ActiveSupport::SafeBuffer)
      html.html_safe
    end
  end

end

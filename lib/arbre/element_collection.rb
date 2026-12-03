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
      return collect(&:to_s).join('').html_safe unless size == 1

      html = first.to_s
      if size > 1 # rendering the child added siblings: go on as collect does
        strings = [html]
        strings << self[strings.size].to_s while strings.size < size
        return strings.join('').html_safe
      end

      # Joining a single String only copies it.
      html = [html].join('') unless html.instance_of?(String) || html.instance_of?(ActiveSupport::SafeBuffer)
      html.html_safe
    end
  end

end

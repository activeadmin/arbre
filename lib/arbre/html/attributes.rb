# frozen_string_literal: true
module Arbre
  module HTML

    class Attributes < Hash
      # Controls, space, ", ', /, = and >, which are not allowed in attribute
      # names. Matched as bytes so names in any ASCII-compatible encoding work.
      INVALID_NAME_CHARACTERS = %r{[\x00-\x20\x7F"'/=>]}n
      # Also matches U+0080 to U+009F, the C1 controls encoded as UTF-8
      INVALID_UTF8_NAME_CHARACTERS = %r{[\x00-\x20\x7F"'/=>]|\xC2[\x80-\x9F]}n
      ROOT_PATH = [].freeze
      private_constant :ROOT_PATH

      def to_s
        html = nil
        flatten_hash.each do |name, value|
          next if value.nil?

          pair = "#{html_escape(attribute_name(name))}=\"#{html_escape(value)}\""
          html ? html << " " << pair : html = pair
        end
        html || String.new(encoding: Encoding::US_ASCII) # what [].join returns
      end

      protected

      def flatten_hash(hash = self, old_path = ROOT_PATH, accumulator = {})
        hash.each do |key, value|
          if value.is_a? Hash
            flatten_hash(value, old_path + [key], accumulator)
          elsif old_path.empty? && (key.instance_of?(Symbol) || key.instance_of?(String))
            accumulator[key.instance_of?(Symbol) ? key.name : key.to_s] = value # what [key].join('-') returns
          else
            accumulator[(old_path + [key]).join('-')] = value
          end
        end
        accumulator
      end

      def attribute_name(name)
        name = name.to_s
        # The common case: a copy of the name, as gsub returns when nothing matches.
        return String.new(name) if name.ascii_only? && !name.match?(INVALID_NAME_CHARACTERS)

        invalid = name.encoding == Encoding::UTF_8 ? INVALID_UTF8_NAME_CHARACTERS : INVALID_NAME_CHARACTERS
        name.b.gsub(invalid, '_').force_encoding(name.encoding)
      end

      def html_escape(s)
        ERB::Util.html_escape(s)
      end
    end

  end
end

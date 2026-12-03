# frozen_string_literal: true
module Arbre
  module HTML

    class Attributes < Hash
      # Controls, space, ", ', /, = and >, which are not allowed in attribute
      # names. Matched as bytes so names in any ASCII-compatible encoding work.
      INVALID_NAME_CHARACTERS = %r{[\x00-\x20\x7F"'/=>]}n
      # Also matches U+0080 to U+009F, the C1 controls encoded as UTF-8
      INVALID_UTF8_NAME_CHARACTERS = %r{[\x00-\x20\x7F"'/=>]|\xC2[\x80-\x9F]}n

      def to_s
        flatten_hash.compact.map do |name, value|
          "#{html_escape(attribute_name(name))}=\"#{html_escape(value)}\""
        end.join ' '
      end

      protected

      def flatten_hash(hash = self, old_path = [], accumulator = {})
        hash.each do |key, value|
          path = old_path + [key]
          if value.is_a? Hash
            flatten_hash(value, path, accumulator)
          else
            accumulator[path.join('-')] = value
          end
        end
        accumulator
      end

      def attribute_name(name)
        name = name.to_s
        invalid = name.encoding == Encoding::UTF_8 ? INVALID_UTF8_NAME_CHARACTERS : INVALID_NAME_CHARACTERS
        name.b.gsub(invalid, '_').force_encoding(name.encoding)
      end

      def html_escape(s)
        ERB::Util.html_escape(s)
      end
    end

  end
end

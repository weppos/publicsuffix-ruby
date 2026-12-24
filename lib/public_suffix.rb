# frozen_string_literal: true

# = Public Suffix
#
# Domain name parser based on the Public Suffix List.
#
# Copyright (c) 2009-2026 Simone Carletti <weppos@weppos.net>

require_relative "public_suffix/domain"
require_relative "public_suffix/version"
require_relative "public_suffix/errors"
require_relative "public_suffix/rule"
require_relative "public_suffix/list"

# PublicSuffix is a Ruby domain name parser based on the Public Suffix List.
#
# The [Public Suffix List](https://publicsuffix.org) is a cross-vendor initiative
# to provide an accurate list of domain name suffixes.
#
# The Public Suffix List is an initiative of the Mozilla Project,
# but is maintained as a community resource. It is available for use in any software,
# but was originally created to meet the needs of browser manufacturers.
module PublicSuffix

  DOT   = "."
  BANG  = "!"
  STAR  = "*"

  # Parses +name+ and returns the {PublicSuffix::Domain} instance.
  #
  # @example Parse a valid domain
  #   PublicSuffix.parse("google.com")
  #   # => #<PublicSuffix::Domain:0x007fec2e51e588 @sld="google", @tld="com", @trd=nil>
  #
  # @example Parse a valid subdomain
  #   PublicSuffix.parse("www.google.com")
  #   # => #<PublicSuffix::Domain:0x007fec276d4cf8 @sld="google", @tld="com", @trd="www">
  #
  # @example Parse a fully qualified domain
  #   PublicSuffix.parse("google.com.")
  #   # => #<PublicSuffix::Domain:0x007fec257caf38 @sld="google", @tld="com", @trd=nil>
  #
  # @example Parse a fully qualified domain (subdomain)
  #   PublicSuffix.parse("www.google.com.")
  #   # => #<PublicSuffix::Domain:0x007fec27b6bca8 @sld="google", @tld="com", @trd="www">
  #
  # @example Parse an invalid (unlisted) domain
  #   PublicSuffix.parse("x.yz")
  #   # => #<PublicSuffix::Domain:0x007fec2f49bec0 @sld="x", @tld="yz", @trd=nil>
  #
  # @example Parse an invalid (unlisted) domain with strict checking (without applying the default * rule)
  #   PublicSuffix.parse("x.yz", default_rule: nil)
  #   # => PublicSuffix::DomainInvalid: `x.yz` is not a valid domain
  #
  # @example Parse an URL (not supported, only domains)
  #   PublicSuffix.parse("http://www.google.com")
  #   # => PublicSuffix::DomainInvalid: http://www.google.com is not expected to contain a scheme
  #
  #
  # @param  name [#to_s] The domain name or fully qualified domain name to parse.
  # @param  list [PublicSuffix::List] The rule list to search, defaults to the default {PublicSuffix::List}
  # @param  ignore_private [Boolean]
  # @return [PublicSuffix::Domain]
  #
  # @raise [PublicSuffix::DomainInvalid] If domain is not a valid domain.
  # @raise [PublicSuffix::DomainNotAllowed] If a rule for +domain+ is found, but the rule doesn't allow +domain+.
  def self.parse(name, list: List.default, default_rule: list.default_rule, ignore_private: false)
    what = normalize(name)
    raise what if what.is_a?(DomainInvalid)

    rule = list.find(what, default: default_rule, ignore_private: ignore_private)

    # rubocop:disable Style/IfUnlessModifier
    if rule.nil?
      raise DomainInvalid, "`#{what}` is not a valid domain"
    end

    left, right = rule.decompose(what)
    if right.nil?
      raise DomainNotAllowed, "`#{what}` is not allowed according to Registry policy"
    end
    # rubocop:enable Style/IfUnlessModifier

    decompose_parts(left, right)
  end

  # Checks whether +domain+ is assigned and allowed, without actually parsing it.
  #
  # This method doesn't care whether domain is a domain or subdomain.
  # The validation is performed using the default {PublicSuffix::List}.
  #
  # @example Validate a valid domain
  #   PublicSuffix.valid?("example.com")
  #   # => true
  #
  # @example Validate a valid subdomain
  #   PublicSuffix.valid?("www.example.com")
  #   # => true
  #
  # @example Validate a not-listed domain
  #   PublicSuffix.valid?("example.tldnotlisted")
  #   # => true
  #
  # @example Validate a not-listed domain with strict checking (without applying the default * rule)
  #   PublicSuffix.valid?("example.tldnotlisted")
  #   # => true
  #   PublicSuffix.valid?("example.tldnotlisted", default_rule: nil)
  #   # => false
  #
  # @example Validate a fully qualified domain
  #   PublicSuffix.valid?("google.com.")
  #   # => true
  #   PublicSuffix.valid?("www.google.com.")
  #   # => true
  #
  # @example Check an URL (which is not a valid domain)
  #   PublicSuffix.valid?("http://www.example.com")
  #   # => false
  #
  #
  # @param  name [#to_s] The domain name or fully qualified domain name to validate.
  # @param  ignore_private [Boolean]
  # @return [Boolean]
  def self.valid?(name, list: List.default, default_rule: list.default_rule, ignore_private: false)
    what = normalize(name)
    return false if what.is_a?(DomainInvalid)

    rule = list.find(what, default: default_rule, ignore_private: ignore_private)

    !rule.nil? && !rule.decompose(what).last.nil?
  end

  # Attempt to parse the name and returns the domain, if valid.
  #
  # This method doesn't raise. Instead, it returns nil if the domain is not valid for whatever reason.
  #
  # @param  name [#to_s] The domain name or fully qualified domain name to parse.
  # @param  list [PublicSuffix::List] The rule list to search, defaults to the default {PublicSuffix::List}
  # @param  ignore_private [Boolean]
  # @return [String]
  def self.domain(name, list: List.default, default_rule: list.default_rule, ignore_private: false)
    what = normalize(name)
    return nil if what.is_a?(DomainInvalid)

    rule = list.find(what, default: default_rule, ignore_private: ignore_private)
    return nil if rule.nil?

    left, right = rule.decompose(what)
    return nil if right.nil? || left.empty?

    sld = if left.getbyte(-1) == 46
            left.split(DOT).last
          elsif (dot = left.byterindex(DOT))
            left.byteslice(dot + 1, left.bytesize - dot - 1)
          else
            left
          end

    sld ? "#{sld}.#{right}" : nil
  rescue PublicSuffix::Error
    nil
  end


  # private

  def self.decompose(name, rule)
    left, right = rule.decompose(name)
    decompose_parts(left, right)
  end

  def self.decompose_parts(left, right)
    if left.empty?
      sld = nil
      trd = nil
    elsif left.getbyte(-1) == 46
      parts = left.split(DOT)
      sld = parts.empty? ? nil : parts.pop
      trd = parts.empty? ? nil : parts.join(DOT)
    elsif (dot = left.byterindex(DOT))
      trd = left.byteslice(0, dot)
      sld = left.byteslice(dot + 1, left.bytesize - dot - 1)
    else
      sld = left
      trd = nil
    end

    Domain.new(right, sld, trd)
  end
  private_class_method :decompose_parts

  # Pretend we know how to deal with user input.
  def self.normalize(name)
    if name.is_a?(String) && name.encoding == Encoding::UTF_8 && name.ascii_only?
      return DomainInvalid.new("Name is blank") if name.empty?

      first_byte = name.getbyte(0)
      last_byte = name.getbyte(-1)
      if first_byte > 32 && last_byte > 32 && last_byte != 46 && !name.match?(/[A-Z]/)
        return DomainInvalid.new("Name starts with a dot") if first_byte == 46
        return DomainInvalid.new(format("%s is not expected to contain a scheme", name)) if name.include?("://")

        return name
      end
    end

    name = encode_utf8(name.to_s)
    return DomainInvalid.new("Name is not valid UTF-8") if name.nil?

    name.strip!
    name.chomp!(DOT)
    name.downcase!

    return DomainInvalid.new("Name is blank") if name.empty?
    return DomainInvalid.new("Name starts with a dot") if name.start_with?(DOT)
    return DomainInvalid.new(format("%s is not expected to contain a scheme", name)) if name.include?("://")

    name
  end

  # Ruby does not match two non-ASCII strings that have different encodings, so
  # the name and the rule values must share one. A byte string needs
  # force_encoding, because encode raises for a byte above 0x7F.
  #
  # @return [String, nil] the name as mutable UTF-8, or nil if it does not hold valid UTF-8
  def self.encode_utf8(name)
    name = if name.encoding == Encoding::BINARY
             name.dup.force_encoding(Encoding::UTF_8)
           else
             name.encode(Encoding::UTF_8)
           end

    name if name.valid_encoding?
  rescue EncodingError
    nil
  end

end

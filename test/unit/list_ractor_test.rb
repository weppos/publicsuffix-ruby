# frozen_string_literal: true

require "test_helper"

class PublicSuffix::ListRactorTest < Minitest::Test

  def setup
    skip "requires Ractor::Port (Ruby 4.0+)" unless defined?(Ractor::Port) && Ractor.respond_to?(:store_if_absent)

    @experimental = Warning[:experimental]
    Warning[:experimental] = false
    PublicSuffix::List.default = nil
  end

  def teardown
    PublicSuffix::List.default = nil
    Warning[:experimental] = @experimental unless @experimental.nil?
  end


  def test_default_in_ractor_when_main_default_is_not_loaded
    assert_equal "example.co.uk", Ractor.new { PublicSuffix.domain("www.example.co.uk") }.value
  end

  def test_default_in_ractor_when_main_default_is_not_shareable
    main_size = PublicSuffix::List.default.size

    results = Ractor.new do
      [PublicSuffix.domain("www.example.co.uk"), PublicSuffix.valid?("example.com"), PublicSuffix.parse("a.blogspot.com").tld]
    end.value

    assert_equal ["example.co.uk", true, "blogspot.com"], results
    assert_equal main_size, PublicSuffix::List.default.size
  end

  def test_default_in_ractor_is_private_to_the_ractor
    main_size = PublicSuffix::List.default.size

    sizes = Ractor.new do
      list = PublicSuffix::List.default
      list.add(PublicSuffix::Rule.factory("ractor-only"))
      [list.size, PublicSuffix::List.default.equal?(list)]
    end.value

    assert_equal [main_size + 1, true], sizes
    assert_equal main_size, PublicSuffix::List.default.size
  end

  def test_default_in_ractor_uses_shareable_main_default
    list = PublicSuffix::List.parse("com\nfoo\n")
    PublicSuffix::List.default = Ractor.make_shareable(list)

    same, size = Ractor.new(list) { |main_list| [PublicSuffix::List.default.equal?(main_list), PublicSuffix::List.default.size] }.value

    assert same
    assert_equal 2, size
  end

  def test_default_in_ractor_sees_list_updated_through_the_main_ractor
    port = Ractor::Port.new
    Ractor.new(port) { |reply| reply << "com\nbar\n" }
    PublicSuffix::List.default = Ractor.make_shareable(PublicSuffix::List.parse(port.receive))

    assert_equal 2, Ractor.new { PublicSuffix::List.default.size }.value

    port = Ractor::Port.new
    Ractor.new(port) { |reply| reply << "com\nbar\nbaz\n" }
    PublicSuffix::List.default = Ractor.make_shareable(PublicSuffix::List.parse(port.receive))

    assert_equal 3, Ractor.new { PublicSuffix::List.default.size }.value
  end

  def test_set_default_in_ractor_raises
    error = Ractor.new do
      PublicSuffix::List.default = PublicSuffix::List.new
    rescue Ractor::IsolationError => e
      e.class
    end.value

    assert_equal Ractor::IsolationError, error
  end

  def test_default_in_main_ractor_remains_mutable
    list = PublicSuffix::List.default
    size = list.size
    list.add(PublicSuffix::Rule.factory("main-only"))

    assert_same list, PublicSuffix::List.default
    assert_equal size + 1, list.size

    list.clear

    assert_equal 0, list.size
  end

end

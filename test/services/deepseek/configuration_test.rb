require "test_helper"

class Deepseek::ConfigurationTest < ActiveSupport::TestCase
  test "reads API settings from Rails credentials" do
    settings = { api_key: "credential-key", model: "credential-model" }.with_indifferent_access
    credentials = Struct.new(:deepseek).new(settings)
    configuration = Deepseek::Configuration.new(credentials:)

    assert_equal "credential-key", configuration.api_key
    assert_equal "credential-model", configuration.model
  end

  test "uses the V4 Flash default when the credential model is blank" do
    settings = { api_key: nil, model: nil }.with_indifferent_access
    credentials = Struct.new(:deepseek).new(settings)
    configuration = Deepseek::Configuration.new(credentials:)

    assert_nil configuration.api_key
    assert_equal "deepseek-v4-flash", configuration.model
  end
end

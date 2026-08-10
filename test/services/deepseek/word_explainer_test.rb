require "test_helper"

class Deepseek::WordExplainerTest < ActiveSupport::TestCase
  class RecordingHttp
    attr_reader :host, :options, :port, :request

    def start(host, port, **options)
      @host = host
      @port = port
      @options = options
      yield self
    end

    def request(request)
      @request = request
      :response
    end
  end

  test "allows enough time to connect and receive a popup explanation" do
    http = RecordingHttp.new
    explainer = Deepseek::WordExplainer.new(
      term: "Suddenly",
      sentence: "Suddenly a White Rabbit ran close by her.",
      http:
    )

    assert_equal :response, explainer.send(:perform_request)
    assert_equal 10, http.options[:open_timeout]
    assert_equal 30, http.options[:read_timeout]
    assert_equal true, http.options[:use_ssl]
    assert_equal "api.deepseek.com", http.host
    assert_equal 443, http.port
  end
end

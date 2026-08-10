require "net/http"

module Deepseek
  class WordExplainer
    class Error < StandardError; end

    ENDPOINT = URI("https://api.deepseek.com/chat/completions")
    OPEN_TIMEOUT = 10
    READ_TIMEOUT = 30
    DEMO_EXPLANATIONS = {
      "remarkable" => { meaning: "非凡的；引人注目的", pronunciation: "/rɪˈmɑːrkəbəl/", part_of_speech: "adjective", simple_english: "unusual or special in a way that makes people notice", note: "常用于形容值得注意的人、事或变化。" },
      "considering" => { meaning: "考虑到；鉴于", pronunciation: "/kənˈsɪdərɪŋ/", part_of_speech: "preposition", simple_english: "when you think about a particular fact", note: "这里不是“正在考虑”，而是引出判断依据。" },
      "waistcoat-pocket" => { meaning: "马甲口袋", pronunciation: "/ˈweɪskəʊt ˌpɒkɪt/", part_of_speech: "noun", simple_english: "a small pocket in a formal vest", note: "waistcoat 是英式英语，美式英语常说 vest。" },
      "burning with curiosity" => { meaning: "好奇心强烈到按捺不住", pronunciation: "phrase", part_of_speech: "idiom", simple_english: "feeling an extremely strong need to know more", note: "burning with + 情绪，表示这种感受非常强烈。" }
    }.freeze

    def initialize(term:, sentence:, http: Net::HTTP)
      @term = term
      @sentence = sentence
      @http = http
    end

    def call
      return local_result unless api_key.present?

      response = perform_request
      data = JSON.parse(response.body)
      raise Error, provider_error(data, response) unless response.is_a?(Net::HTTPSuccess)

      parsed = JSON.parse(data.dig("choices", 0, "message", "content"))
      parsed.symbolize_keys.merge(provider: "deepseek")
    rescue JSON::ParserError, KeyError => error
      raise Error, "The explanation service returned an unexpected response. Please try again. (#{error.class})"
    rescue Net::ReadTimeout => error
      log_transport_error(error)
      raise Error, "DeepSeek is taking longer than expected. Please try again."
    rescue Net::OpenTimeout, SocketError, SystemCallError => error
      log_transport_error(error)
      raise Error, "Could not connect to DeepSeek. Please try again."
    end

    private

    def api_key
      return if Rails.env.test?

      Deepseek::Configuration.api_key
    end

    def perform_request
      request = Net::HTTP::Post.new(ENDPOINT)
      request["Authorization"] = "Bearer #{api_key}"
      request["Content-Type"] = "application/json"
      request.body = {
        model: Deepseek::Configuration.model,
        thinking: { type: "disabled" },
        response_format: { type: "json_object" },
        temperature: 0.2,
        max_tokens: 300,
        messages: [
          { role: "system", content: system_prompt },
          { role: "user", content: "Selected text: #{@term}\nSentence: #{@sentence}" }
        ]
      }.to_json

      @http.start(
        ENDPOINT.host,
        ENDPOINT.port,
        use_ssl: true,
        open_timeout: OPEN_TIMEOUT,
        read_timeout: READ_TIMEOUT
      ) do |http|
        http.request(request)
      end
    end

    def system_prompt
      <<~PROMPT
        You help Chinese middle-school ESL learners read English novels without leaving the story.
        Explain the selected word or phrase only as it is used in the supplied sentence.
        Return JSON with exactly these string keys: meaning (concise Simplified Chinese), pronunciation,
        part_of_speech, simple_english (CEFR A2-B1), and note (one useful Chinese usage or context note).
        Do not use markdown and do not add facts unrelated to the sentence.
      PROMPT
    end

    def local_result
      known = DEMO_EXPLANATIONS[@term.downcase]
      return known.merge(provider: "demo") if known

      {
        meaning: "已标记为生词",
        pronunciation: "—",
        part_of_speech: "word or phrase",
        simple_english: "Connect DeepSeek to get a context-aware explanation.",
        note: "请管理员在 Rails credentials 中配置 DeepSeek API Key，以启用上下文中文释义。",
        provider: "demo"
      }
    end

    def provider_error(data, response)
      data.dig("error", "message").presence || "DeepSeek request failed (HTTP #{response.code})."
    end

    def log_transport_error(error)
      Rails.logger.warn("[Deepseek::WordExplainer] #{error.class}: #{error.message}")
    end
  end
end

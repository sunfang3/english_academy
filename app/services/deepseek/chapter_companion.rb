require "net/http"

module Deepseek
  class ChapterCompanion
    class Error < StandardError; end

    ENDPOINT = URI("https://api.deepseek.com/chat/completions")
    LEARNER_TERMS = {
      "curiosity" => "好奇心",
      "remarkable" => "非凡的；引人注目的",
      "occurred" => "发生；（想法）浮现",
      "fortunately" => "幸运地",
      "anxiously" => "焦急地",
      "declared" => "宣布；声明",
      "muttering" => "低声自言自语",
      "splendidly" => "华丽地；极好地",
      "uncomfortable" => "不舒服的；不自在的",
      "familiar" => "熟悉的"
    }.freeze

    def initialize(title:, content:)
      @title = title
      @content = content
    end

    def call
      return fallback if Rails.env.test? || Deepseek::Configuration.api_key.blank?

      response = perform_request
      data = JSON.parse(response.body)
      unless response.is_a?(Net::HTTPSuccess)
        raise Error, data.dig("error", "message").presence || "DeepSeek companion generation failed."
      end

      parsed = JSON.parse(data.dig("choices", 0, "message", "content"))
      normalize(parsed)
    rescue JSON::ParserError, NoMethodError
      raise Error, "DeepSeek returned an invalid chapter companion."
    rescue Net::OpenTimeout, Net::ReadTimeout, SocketError
      raise Error, "DeepSeek timed out while preparing a chapter companion."
    end

    private

    def perform_request
      request = Net::HTTP::Post.new(ENDPOINT)
      request["Authorization"] = "Bearer #{Deepseek::Configuration.api_key}"
      request["Content-Type"] = "application/json"
      request.body = {
        model: Deepseek::Configuration.model,
        thinking: { type: "disabled" },
        response_format: { type: "json_object" },
        temperature: 0.2,
        max_tokens: 1_400,
        messages: [
          { role: "system", content: system_prompt },
          { role: "user", content: "Chapter: #{@title}\n\n#{@content.first(45_000)}" }
        ]
      }.to_json

      Net::HTTP.start(ENDPOINT.host, ENDPOINT.port, use_ssl: true, open_timeout: 10, read_timeout: 30) do |http|
        http.request(request)
      end
    end

    def system_prompt
      <<~PROMPT
        Build a chapter companion for a Chinese middle-school ESL learner reading an English novel.
        Return JSON with arrays named words, phrases, and idioms. Each item must contain string keys
        term, meaning (concise Simplified Chinese), and context (simple English explaining its use here).
        Select only high-value items that genuinely occur in the chapter: at most 8 words, 6 phrases,
        and 4 idioms. Avoid names and easy A1 vocabulary. Output JSON only.
      PROMPT
    end

    def normalize(result)
      %w[words phrases idioms].to_h do |kind|
        items = Array(result[kind]).first(kind == "words" ? 8 : 6).filter_map do |item|
          next unless item.is_a?(Hash) && item["term"].present? && item["meaning"].present?

          item.slice("term", "meaning", "context")
        end
        [ kind, items ]
      end
    end

    def fallback
      downcased = @content.downcase
      words = LEARNER_TERMS.filter_map do |term, meaning|
        { term:, meaning:, context: "Found in this chapter." } if downcased.include?(term)
      end.first(8)

      phrases = {
        "out of sight" => "看不见；超出视线",
        "ought to" => "应该",
        "at once" => "立刻，马上",
        "in a hurry" => "匆忙地",
        "make out" => "看清；理解",
        "at last" => "最终；终于"
      }.filter_map do |term, meaning|
        { term:, meaning:, context: "A useful phrase from this chapter." } if downcased.include?(term)
      end.first(6)

      { words:, phrases:, idioms: [] }
    end
  end
end

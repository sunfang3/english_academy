module CurrentLearner
  extend ActiveSupport::Concern

  included do
    helper_method :current_learner
  end

  private

  def current_learner
    @current_learner ||= begin
      token = cookies.signed[:learner_token]
      learner = Learner.find_by(session_token: token) if token.present?
      learner ||= Learner.create!(session_token: SecureRandom.hex(24))
      cookies.signed.permanent[:learner_token] = {
        value: learner.session_token,
        httponly: true,
        same_site: :lax
      }
      learner
    end
  end
end

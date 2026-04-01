module Api
  module V1
    class BlogSubscriptionsController < ApplicationController
      allow_unauthenticated_access only: :create
      rate_limit to: 10, within: 3.minutes, only: :create, with: -> {
        render json: { message: "Please try again in a few minutes." }, status: :too_many_requests
      }

      SUCCESS_MESSAGE = "Thanks. If that address can receive messages, we will email next steps shortly.".freeze

      def create
        verification = BlogSubscriptions::TurnstileVerifier.new.verify(
          token: blog_subscription_params[:turnstile_token],
          remote_ip: request.remote_ip,
        )

        unless verification.success?
          return render_verification_error(verification)
        end

        BlogSubscriptions::UpsertFromWebForm.new(
          email_address: blog_subscription_params[:email_address],
          ip_address: request.remote_ip,
          user_agent: request.user_agent,
        ).call

        render json: { message: SUCCESS_MESSAGE }
      rescue ActiveRecord::RecordInvalid => error
        render json: {
          message: "Please correct the highlighted fields.",
          errors: error.record.errors.to_hash(true),
        }, status: :unprocessable_entity
      end

      private
        def blog_subscription_params
          payload = params[:blog_subscription]
          payload = params unless payload.is_a?(ActionController::Parameters) && payload.present?
          payload.permit(:email_address, :turnstile_token)
        end

        def render_verification_error(verification)
          if verification.configuration_error?
            render json: { message: "Subscriptions are temporarily unavailable." }, status: :service_unavailable
          else
            render json: {
              message: verification.message,
              errors: { base: [ verification.message ] },
            }, status: :unprocessable_entity
          end
        end
    end
  end
end

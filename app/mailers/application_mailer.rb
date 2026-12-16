class ApplicationMailer < ActionMailer::Base
  default from: -> { ENV.fetch("MAIL_FROM", "Conduta <no-reply@conduta.local>") },
          reply_to: -> { ENV["MAIL_REPLY_TO"].presence }
  layout "mailer"
end

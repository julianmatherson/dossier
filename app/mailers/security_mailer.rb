class SecurityMailer < ApplicationMailer
  def privileged_mfa_code(user:, code:)
    @user = user
    @code = code

    mail to: user.email, subject: "Your Dossier security code"
  end
end

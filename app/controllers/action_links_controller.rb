class ActionLinksController < ApplicationController
  before_action :set_action_link

  def show
    return unless @action_link.available_for_completion?

    if @action_link.pending?
      @action_link.update_columns(status: "viewed", last_accessed_at: Time.current)
    else
      @action_link.update_columns(last_accessed_at: Time.current)
    end
  end

  def complete
    unless @action_link.available_for_completion?
      status = @action_link.past_expiry? ? :gone : :unprocessable_content
      return render :show, status: status
    end

    ActionLinks::Completer.call(action_link: @action_link)
    redirect_to action_link_path(@action_link.token), notice: "Action recorded."
  end

  private

  def set_action_link
    @action_link = ActionLink.find_by!(token: params[:token])
  end
end

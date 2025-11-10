class HomeController < ApplicationController
  def index
    @public_stats = {
      providers: AiProvider.count,
      sessions: ChatSession.count,
      messages: ChatMessage.count
    }
  end
end

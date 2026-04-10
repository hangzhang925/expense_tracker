class HomeController < ApplicationController
  def index
    render_spa_shell and return if spa_shell_available?
  end

  private

  def spa_shell_available?
    File.exist?(spa_shell_path)
  end

  def spa_shell_path
    Rails.root.join("frontend", "dist", "index.html")
  end

  def render_spa_shell
    render file: spa_shell_path, layout: false, content_type: "text/html"
  end
end

Rails.application.config.session_store(
  :cookie_store,
  key: "_expense_tracker_session",
  expire_after: 30.days,
  same_site: :lax,
  secure: Rails.env.production?,
  httponly: true
)

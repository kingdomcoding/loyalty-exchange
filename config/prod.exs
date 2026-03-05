import Config

# Do not print debug messages in production
config :logger, level: :info

# Ignore missed Ash notifications in production (expected inside Repo.transaction)
config :ash, :missed_notifications, :ignore

# Runtime production configuration, including reading
# of environment variables, is done on config/runtime.exs.

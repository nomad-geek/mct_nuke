import Config

if config_env() == :prod do
  config :mct_nuke, start: true
end

if config_env() != :test do
  if ip = System.get_env("BIND_TO_IP") do
    config :mct_nuke, bind_to_ip: ip
  end

  if port = System.get_env("BIND_TO_PORT") do
    config :mct_nuke, bind_to_port: String.to_integer(port)
  end
end

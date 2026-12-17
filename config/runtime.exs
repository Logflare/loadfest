import Config

if System.get_env("LOGFLARE_PUBLIC_API_KEY") do
  config :loadfest,
    api_key: System.get_env("LOGFLARE_PUBLIC_API_KEY")
end

case System.get_env("LOADFEST_ENDPOINT") do
  endpoint when endpoint not in [nil, ""] ->
    config :loadfest, endpoint: endpoint

  _ ->
    :ok
end

case System.get_env("LOADFEST_SOURCE_NAMES", "") |> String.split(",", trim: true) do
  [] -> :ok
  source_names -> config :loadfest, source_names: source_names
end

# Ceiling on successful requests per second for this node, so load can be sized to a target instead of
# following the node's CPU. Unset keeps the default (effectively unlimited). Requests Logflare
# rejects don't count, so a 4xx doesn't slow the worker down on its own.
case System.get_env("LOADFEST_MAX_RPS", "") do
  "" ->
    :ok

  value ->
    case Integer.parse(value) do
      {max_rps, ""} when max_rps > 0 ->
        config :loadfest, max_rps: max_rps

      _ ->
        raise "LOADFEST_MAX_RPS must be a positive integer, got: #{inspect(value)}"
    end
end

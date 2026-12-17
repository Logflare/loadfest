# LoadFest

Quick load tester for Logflare.

## Configuration

Set at runtime (`config/runtime.exs`):

| Variable | Meaning |
| --- | --- |
| `LOGFLARE_PUBLIC_API_KEY` | API key with ingest access to the sources below. |
| `LOADFEST_ENDPOINT` | Logflare ingest URL. |
| `LOADFEST_SOURCE_NAMES` | Comma-separated source names to send to. |
| `LOADFEST_MAX_RPS` | Optional. Ceiling on **successful** requests per second for the node; unset is effectively unlimited. |

Without `LOADFEST_MAX_RPS` the request rate follows the node's CPU (one worker per scheduler, each sending as
fast as Logflare answers). Set it to size load to a target, for example `LOADFEST_MAX_RPS=50`. Each request
carries 1 to 1000 events (about 360 on average), so events per second is roughly 360 times the rate. The ceiling is approximate: requests already in flight when it is reached still finish, so the rate can run a
few above it (about 8 over a 20 ceiling on a 10 core machine). Requests Logflare rejects, such as a 429 over its
API quota, don't count towards the ceiling.

## Installation

If [available in Hex](https://hex.pm/docs/publish), the package can be installed
by adding `loadfest` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:loadfest, "~> 0.1.0"}
  ]
end
```

Documentation can be generated with [ExDoc](https://github.com/elixir-lang/ex_doc)
and published on [HexDocs](https://hexdocs.pm). Once published, the docs can
be found at [https://hexdocs.pm/loadfest](https://hexdocs.pm/loadfest).

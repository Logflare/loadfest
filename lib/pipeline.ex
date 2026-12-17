defmodule Loadfest.Pipeline do
  use Broadway

  alias Broadway.Message
  require Logger
  @default_max_rps 100_000
  @valid_fixture_sources Loadfest.Fixtures.sources()
  defmodule Producer do
    use GenStage

    def start_link(number) do
      GenStage.start_link(__MODULE__, [])
    end

    def init(_) do
      {:producer, :ok}
    end

    def handle_demand(demand, state) when demand > 0 do
      num = Enum.random([1, 50, 250, 500, 1000])
      text = Enum.random(["aaa","bbb", "ccc", "ddd", "eee"])

      messages =
        for _i <- 1..demand do
          %Broadway.Message{
            data: Loadfest.Worker.make_batch(num, text),
            acknowledger: {__MODULE__, :ack, 3}
          }
        end

      {:noreply, messages, state}
    end

    def ack(_, _, _) do
      :ok
    end
  end

  def start_link(_opts) do
    Logger.info("Starting pipeline with #{4 * System.schedulers_online()} concurrency")

    Broadway.start_link(__MODULE__,
      name: __MODULE__,
      producer: [
        module: {Loadfest.Pipeline.Producer, []}
      ],
      processors: [
        default: [concurrency: System.schedulers_online(), max_demand: 1]
      ]
    )
  end

  defp fixture_prefix("loadfest." <> suffix) when suffix in @valid_fixture_sources, do: suffix
  defp fixture_prefix(_), do: nil

  def handle_message(_processor_name, message, _context) do
    source_names = Application.get_env(:loadfest, :source_names)
    name = Enum.random(source_names)

    batch =
      case fixture_prefix(name) do
        nil -> message.data
        prefix -> for _ <- 1..length(message.data), do: Loadfest.Fixtures.random_event(prefix)
      end

    body = %{
      source_name: name,
      batch: batch
    }

    rps = Loadfest.Counter.requests()

    # Read per message, not at compile time, so LOADFEST_MAX_RPS in config/runtime.exs takes effect.
    if rps < Application.get_env(:loadfest, :max_rps, @default_max_rps) do
      request = Loadfest.Client.send(name, body)

      if request.status == 200 do
        Loadfest.Counter.add(length(message.data))
      end

      if request.status >= 400 do
        Logger.warning("#{request.status} | #{inspect(request.body)}")
      end
    else
      # Over the ceiling for this second. Without a pause the worker spins on the counter until the
      # next window, burning the CPU the ceiling is meant to save.
      Process.sleep(10)
    end

    message
  end
end

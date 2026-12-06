defmodule Vps.StartWhenOnline do
  @moduledoc """
  Starts Bruddahbot once the network can reach Slack, so its first calls don't fail
  with `nxdomain` during boot.

  It waits for VintageNet to report `:internet`, then for `slack.com` to resolve:
  name lookups keep failing for several seconds after `:internet`. If DNS still
  fails after 60 attempts a second apart, it starts the bot anyway and leaves
  the retrying to the bot.

  Bruddahbot is in the release but not started at boot (`applications:
  [bruddahbot: :load]` in `mix.exs`). It starts as a temporary application, so it
  can never take the node down.
  """
  use Task, restart: :transient

  require Logger

  # VintageNet is only a dependency on targets.
  @compile {:no_warn_undefined, VintageNet}

  @dns_host ~c"slack.com"
  @dns_attempts 60

  def start_link(_arg), do: Task.start_link(&run/0)

  defp run do
    VintageNet.subscribe(["connection"])

    if VintageNet.get(["connection"]) != :internet do
      Logger.info("Bruddahbot waiting for an internet connection")

      receive do
        {VintageNet, ["connection"], _old, :internet, _meta} -> :ok
      end
    end

    wait_for_dns(@dns_attempts)
    start_bruddahbot()
  end

  defp wait_for_dns(0) do
    Logger.warning("Bruddahbot starting although #{@dns_host} doesn't resolve yet")
  end

  defp wait_for_dns(attempts) do
    case :inet.gethostbyname(@dns_host) do
      {:ok, _} ->
        :ok

      {:error, reason} ->
        if attempts == @dns_attempts,
          do: Logger.info("Bruddahbot waiting for #{@dns_host} to resolve (#{inspect(reason)})")

        Process.sleep(1_000)
        wait_for_dns(attempts - 1)
    end
  end

  @doc "Starts Bruddahbot, logging rather than crashing if it can't."
  def start_bruddahbot do
    case Application.ensure_all_started(:bruddahbot) do
      {:ok, _apps} -> :ok
      {:error, reason} -> Logger.error("Bruddahbot failed to start: #{inspect(reason)}")
    end
  end
end

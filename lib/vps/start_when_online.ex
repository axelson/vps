defmodule Vps.StartWhenOnline do
  @moduledoc """
  Starts Bruddahbot once VintageNet reports an internet connection, so its first
  Slack calls don't fail on DNS during boot.

  Bruddahbot is in the release but not started at boot (`applications:
  [bruddahbot: :load]` in `mix.exs`). It starts as a temporary application, so it
  can never take the node down.
  """
  use Task, restart: :transient

  require Logger

  # VintageNet is only a dependency on targets.
  @compile {:no_warn_undefined, VintageNet}

  def start_link(_arg), do: Task.start_link(&run/0)

  defp run do
    VintageNet.subscribe(["connection"])

    if VintageNet.get(["connection"]) != :internet do
      Logger.info("Bruddahbot waiting for an internet connection")

      receive do
        {VintageNet, ["connection"], _old, :internet, _meta} -> :ok
      end
    end

    start_bruddahbot()
  end

  @doc "Starts Bruddahbot, logging rather than crashing if it can't."
  def start_bruddahbot do
    case Application.ensure_all_started(:bruddahbot) do
      {:ok, _apps} -> :ok
      {:error, reason} -> Logger.error("Bruddahbot failed to start: #{inspect(reason)}")
    end
  end
end

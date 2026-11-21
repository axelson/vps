defmodule FileHosting.MixProject do
  use Mix.Project

  def project do
    [
      app: :file_hosting,
      version: "0.1.0",
      elixir: "~> 1.17",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: aliases()
    ]
  end

  def cli do
    [preferred_envs: [precommit: :test, check: :test]]
  end

  def application do
    [
      mod: {FileHosting.Application, []},
      extra_applications: [:logger]
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp deps do
    [
      {:phoenix, "~> 1.7"},
      {:jason, "~> 1.4"},
      {:bandit, "~> 1.0"}
    ]
  end

  defp aliases do
    [
      "check.common": [
        "compile --warnings-as-errors",
        "deps.unlock --check-unused",
        "format --check-formatted"
      ],
      precommit: ["check.common", "test --stale"],
      check: ["check.common", "test"]
    ]
  end
end

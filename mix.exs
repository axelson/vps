defmodule Vps.MixProject do
  use Mix.Project

  @app :vps
  @version "0.1.0"
  @all_targets [:rpi, :rpi0, :rpi2, :rpi3, :rpi3a, :rpi4, :bbb, :osd32mp1, :x86_64]

  def project do
    [
      app: @app,
      version: @version,
      elixir: "~> 1.17",
      elixirc_paths: elixirc_paths(Mix.env()),
      archives: [nerves_bootstrap: "~> 1.10"],
      start_permanent: Mix.env() == :prod,
      build_embedded: true,
      aliases: aliases(),
      deps: deps(),
      releases: [{@app, release()}]
    ]
  end

  def cli do
    [
      preferred_targets: [run: :host, test: :host, precommit: :host, check: :host],
      preferred_envs: [precommit: :test, check: :test]
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      mod: {Vps.Application, []},
      extra_applications: [:logger, :runtime_tools]
    ]
  end

  # Specifies which paths to compile per environment.
  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      # Dependencies for all targets
      {:nerves, "~> 1.15", runtime: false},
      {:shoehorn, "~> 0.9.1"},
      {:ring_logger, "~> 0.10"},
      {:toolshed, "~> 0.3"},
      # {:phoenix, "~> 1.7.1", override: true},
      {:phoenix, "~> 1.7.1"},
      {:ecto_sqlite3, "~> 0.9"},
      {:telemetry_metrics, "~> 1.0"},
      {:telemetry_poller, "~> 1.0"},
      {:jason, "~> 1.0"},
      {:bandit, ">= 0.6.8"},
      {:site_encrypt, "~> 0.7.0"},
      # {:site_encrypt, path: "~/dev/forks/site_encrypt"},
      # {:site_encrypt, github: "axelson/site_encrypt", branch: "update-deps"},

      {:main_proxy, "~> 0.3.0"},
      # {:main_proxy, path: "~/dev/forks/main_proxy"},
      # {:main_proxy, github: "axelson/main_proxy", branch: "add-telemetry"},
      # {:main_proxy, github: "axelson/main_proxy", branch: "ugprade-to-1.7-redux"},
      {:exsync, github: "falood/exsync", only: :dev},

      # The sub-applications
      {:gviz, github: "axelson/dep_viz"},
      {:makeup_live, github: "axelson/makeup_live_format"},
      {:sketchpad, github: "axelson/sketchpad"},
      {:jamroom, github: "axelson/jamroom"},
      # In-repo, kept standalone so it can be extracted (see apps/file_hosting/docs/design.md)
      {:file_hosting, path: "apps/file_hosting"},
      # Slack bot (private repo, so SSH); starts disabled without tokens. Not started
      # at boot: Vps.Application starts it, on targets once the network is up. See
      # docs/bruddahbot.md
      {:bruddahbot, git: "git@github.com:axelson/bruddahbot-reborn.git", runtime: false},

      # helpers
      {:log_viz, github: "axelson/log_viz"},

      # Dependencies for all targets except :host
      {:nerves_runtime, "~> 0.13", targets: @all_targets},
      {:nerves_pack, "~> 0.7.0", targets: @all_targets},
      # {:nerves_ssh, path: "deps/nerves_ssh", targets: @all_targets, override: true},

      # Dependencies for specific targets
      {:nerves_system_x86_64, "~> 1.33", runtime: false, targets: :x86_64},
      # General
      {:nerves_system_br, "~> 1.35", runtime: false}
    ]
  end

  def release do
    [
      overwrite: true,
      # In the release and loaded at boot, but not started (see Vps.StartWhenOnline)
      applications: [bruddahbot: :load],
      cookie: "#{@app}_cookie",
      include_erts: &Nerves.Release.erts/0,
      steps: [&Nerves.Release.init/1, :assemble],
      strip_beams: Mix.env() == :prod or [keep: ["Docs", "Dbgi"]],
      config_providers: [{Vps.RuntimeConfigProvider, "/data/.target.secret.exs"}]
    ]
  end

  defp aliases do
    [
      setup: ["deps.get"],
      "check.common": [
        &ensure_host_target!/1,
        "compile --warnings-as-errors",
        "deps.unlock --check-unused",
        "format --check-formatted"
      ],
      precommit: [
        "check.common",
        "test --stale",
        "cmd --cd apps/file_hosting mix precommit"
      ],
      check: [
        "check.common",
        "test",
        "cmd --cd apps/file_hosting mix check",
        "cmd env MIX_TARGET=x86_64 MIX_ENV=prod VPS_INSTANCE=production mix compile --warnings-as-errors",
        "cmd --cd apps/file_hosting/skill/lint go vet ./..."
      ]
    ]
  end

  # preferred_targets only applies when MIX_TARGET is unset, and the deploy
  # instructions export MIX_TARGET=x86_64, so fail fast instead of checking the
  # wrong target.
  defp ensure_host_target!(_args) do
    if Mix.target() != :host do
      Mix.raise("precommit/check must run on the host target; unset MIX_TARGET or set it to host")
    end
  end
end

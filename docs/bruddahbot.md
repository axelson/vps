# Bruddahbot

The HiCapacity Slack bot, from the private repo
[`axelson/bruddahbot-reborn`](https://github.com/axelson/bruddahbot-reborn). It's an
OTP application dependency: it starts once the network is up, connects over Socket
Mode, and needs no public URL or endpoint. Its design is in that repo's
`docs/DESIGN.md`.

- **Startup:** it's in the release but not started at boot (`runtime: false` and
  `applications: [bruddahbot: :load]` in `mix.exs`). `Vps.StartWhenOnline` starts
  it once VintageNet reports `:internet` and `slack.com` resolves, so its first
  Slack calls don't fail on DNS. It runs as a temporary application, so it can't take the node down.
- **Host:** without tokens it starts disabled and keeps its database in
  `tmp/bruddahbot.db`. `Bruddahbot.status()` says why it's disabled.
- **Device:** tokens come from `/data/.target.secret.exs`, and the database is
  `/data/bruddahbot.db`. Migrations run at boot.
- **Fetching the dep:** the repo is private, so `mix deps.get` uses SSH
  (`git@github.com:…`) and needs a key with access to it.
- **One connection per app:** Slack spreads events across every open Socket Mode
  connection, so don't run the bot locally (`iex -S mix` in bruddahbot-reborn) with
  the same app's tokens while the device is connected.

## First deploy

Copy the database and write the secrets before the firmware with Bruddahbot first
boots. Otherwise the migrator creates an empty `/data/bruddahbot.db`.

### 1. Tokens (the @bruddahbot2 app)

At <https://api.slack.com/apps>, open the app:

- **App token (`xapp-…`):** Basic Information → App-Level Tokens. Generate a new
  token with the `connections:write` scope, for example named `vps`. That keeps it
  separate from the laptop's `.env`, so either can be revoked on its own.
- **Bot token (`xoxb-…`):** OAuth & Permissions → Bot User OAuth Token. There's one
  per install, so it's the same as the laptop's.
- **Optional:** in App Manifest, paste the repo's `slack/manifest.yml`, which drops
  the import-only user scopes, then reinstall if Slack asks.
- **Events:** check that Event Subscriptions → bot events lists
  `member_joined_channel`, which the join greeting needs.

### 2. Database

From the bruddahbot-reborn checkout:

```sh
sftp vultr <<< 'put tmp/import/frozen/bruddahbot.db /data/bruddahbot.db'
```

On the device (`ssh vultr`), check the copy:

```elixir
:crypto.hash(:sha256, File.read!("/data/bruddahbot.db")) |> Base.encode16(case: :lower)
# "b99b9bababb7816bea0769789ce8b52eec060e1deee51b44fb6a9cf5a9cf3896"
```

### 3. Secrets

On the device, append to `/data/.target.secret.exs`. Check that the file doesn't
already have a `:bruddahbot` block first, with
`File.read!("/data/.target.secret.exs")`.

```elixir
File.write!("/data/.target.secret.exs", ~S"""

config :bruddahbot,
  app_token: "xapp-...",
  bot_token: "xoxb-..."
""", [:append])
```

`greeting_channels` is optional. The default is `#bruddahbot-reborn`, `#hui-ad` and
`#general`.

### 4. Deploy and check

Deploy as in [DEVELOPMENT.md](../DEVELOPMENT.md). The upload reboots the device.
Then, on the device:

```elixir
Bruddahbot.status()
# Bruddahbot: connected …
```

## Changing tokens later

Edit `/data/.target.secret.exs`, then `:init.restart()`, or reboot.

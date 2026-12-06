# Development

## Bootstrapping

See `docs/bootstrapping.md` for initial bootstrapping instructions

## Checks

Run on the host target (unset `MIX_TARGET` first if you've exported it for a deploy):

- `mix precommit` — fast: compile with warnings as errors, unused lock entries,
  formatting, and stale tests, for the root app and `apps/file_hosting`
- `mix check` — the same in full, plus an `x86_64`/`prod` compile with warnings as
  errors and `go vet` on the file_hosting lint tool

## Deploy to production (vultr.com) with nerves_system_x86_64 (current)

Build and upload — set `VPS_INSTANCE` to select the domain config:

```sh
# poc3
export VPS_INSTANCE=poc3 MIX_TARGET=x86_64 MIX_ENV=prod
mix compile --warnings-as-errors && mix firmware && ./upload.sh vultr

# production
export VPS_INSTANCE=production MIX_TARGET=x86_64 MIX_ENV=prod
mix compile --warnings-as-errors && mix firmware && ./upload.sh vultr
```

The first deploy that includes file_hosting (files.jasonaxelson.com) needs DNS, a
secret-file update, and a Keychain token; see the production checklist in
`apps/file_hosting/docs/design.md`.

The first deploy that includes Bruddahbot (the Slack bot) needs its database
copied and its tokens added to the secret file before the upload; see
`docs/bruddahbot.md`.

SSH listens on port 38417, not 22 (`config/target.exs`). `~/.ssh/config` needs:

```ssh-config
Host vultr
  HostName 144.202.117.48
  Port 38417
```

If `upload.sh` doesn't exist, generate it first:

```sh
MIX_TARGET=x86_64 MIX_ENV=prod mix firmware.gen.script
```

## Deploy to qemu (development)

```
export MIX_TARGET=x86_64 MIX_ENV=prod VPS_INSTANCE=qemu
./scripts/qemu-run.sh [--fresh]
mix compile --warnings-as-errors && mix firmware && ./scripts/qemu-upload.sh
./scripts/qemu-ssh.sh
```

Visit http://localhost:8080

## Troubleshooting

If the ssl settings are not applied correctly then re-compile the deps

```
mix deps.compile gviz makeup_live sketchpad jamroom --force
```

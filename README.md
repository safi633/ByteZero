# ByteZero

ApiRoute gateway + DSH multi-agent harness: a web-deployable control plane that
turns the DSH coding agent into a z.ai-style product experience — public site,
settings surface, workspace build panel, harness watchdog, and live site deploy.

**Live deployment:** https://zerobyte-p2la.zai-ai.site (function v34)

## Architecture (3 layers)

| Layer | What it is | Where |
| --- | --- | --- |
| Harness dsh | The coding agent runtime (port 3080) | `mini-services/harness-service/` |
| ApiRoute gateway | Standalone Next.js gateway fronting the real z.ai backend (`127.0.0.1:3001`) | `src/` |
| Public multiplexer | Public site + API surface on port 3000, served at the live URL | `src/` + `Caddyfile` |

Key subsystems:

- `src/app/api/` — gateway routes: model proxy with 429 backoff, watchdog,
  workspace activity/focus/publish, harness diag, settings persistence.
- `mini-services/harness-service/start-harness.mjs` — harness boot: env
  injection (`APIROUTE_MASTER_KEY`), AGENTS.md managed-block regeneration,
  retry policy (8x backoff), disk guard.
- `mini-services/harness-service/patches/` — runtime patches
  (`zai-model-catalog.mjs` for glm-4/5.3/5.3-flash + efforts,
  `agent-runtime-fixes.mjs`, brand/settings nav patches).
- `mini-services/harness-service/apiroute-mcp/` + `apiroute-plugins/` — MCP
  servers and plugins (memory, market, net, workspace incl. `workspace_publish`
  -> public `/space/<slug>/` URLs; browser; websearch; settings).
- `scripts/` — E2E regression (`zcode-settings-e2e.mjs`, 102 live checks),
  diag, deploy pipeline (`build-zcode-stage.sh`, zcode-site deploy).

## Repo layout & snapshot/

The full source (~1,064 tracked files, ~9 MB) ships as two compressed bundles:

| Bundle | Contents | Files | tar.xz | sha256 |
| --- | --- | --- | --- | --- |
| `core` | harness glue: patches, MCP, plugins, start-harness, skills, db, root configs + `snapshot/manifest.tsv` | 99 | 138,420 B | `1f04dcb79dd2d794100fb51a05dea23d11a2b4149d0e308b66b5509b339290ea` |
| `rest` | `src/` + `scripts/` + `apiroute-plugins/` | 342 | 331,016 B | `e40ca597c45e6ff0661e22c2ee23ff15ad29c94e5cd1df5ec1c5589255e9ca6b` |

Each bundle is base64-encoded and split into chunks (`snapshot/core-00..03`,
`snapshot/rest-00..08`). Restore the complete working tree:

```bash
./restore.sh target-dir   # verifies sha256 of both bundles, extracts all files
```

`snapshot/manifest.tsv` (inside the core bundle) lists all 1,064 tracked files
with size + sha256-12. `docs/HISTORY.md` preserves the commit narrative
(acts IX-XL).

### Why bundles instead of loose files?

The complete tree is ~78 MB with runtime junk that a file-by-file push cannot
carry: 56.6 MB of `.tar.br` node-runtime vendor parts (downloaded at boot), an
8.7 MB copied seed-skills library, lockfiles and browser cache. Those are
regenerable and intentionally outside the bundles — every one is still listed
in `snapshot/manifest.tsv`.

## Security notes

- Private repo by design: the tree contains the **synthetic, self-issued**
  gateway master key (`sk-apiroute-master-...`) used to authenticate callers to
  the local gateway. It is not a cloud credential; rotate it any time via the
  settings surface.
- The harness-internal session grant file (`dsh-home/.credentials.yaml`) and
  the real `.env` are **not** included.
- No provider/cloud API keys exist in the tree; real z.ai credentials live only
  inside the gateway sandbox.

## Running

```bash
npm install            # gateway deps
npm run build          # next build
bash scripts/build-zcode-stage.sh
node skills/site-deploy/scripts/zcode-site.mjs deploy .zcode-site/stage
PROBE_BASE=https://zerobyte-p2la.zai-ai.site node scripts/zcode-settings-e2e.mjs
```

The harness service boots via `mini-services/harness-service/start-harness.mjs`
(after vendoring its node runtime), which starts dsh on :3080 and registers the
managed AGENTS.md block; the gateway (:3001) and public multiplexer (:3000)
front it at the live URL.

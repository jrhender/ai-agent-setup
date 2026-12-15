# claude-statusline sandbox kit

A Docker Sandboxes **mixin kit** (spec v3) that installs
[daniel3303/ClaudeCodeStatusLine](https://github.com/daniel3303/ClaudeCodeStatusLine)
into every `sbx run claude` sandbox and wires it into `~/.claude/settings.json`.

> **Needs sbx 0.51 or later.** From 0.51 the built-in `claude` agent is a v3 kit, and
> a sandbox can't mix v3 kits with v1/v2 kits. This kit was a v1 `spec.yaml` until
> December 2026; it is now the v3 pair `claude-statusline.yaml` +
> `claude-statusline.dockerfile`. If you see
> `cannot mix v3 kits with v1/v2 kits`, pull this repo.

## What it does

1. **Image overlay** (`claude-statusline.dockerfile`): bakes the vendored
   `statusline.sh` and a small `run.sh` wrapper into
   `/home/agent/.claude/statusline/`, owned by `agent` and executable. v3 has no
   `files/` convention; a mixin's image layers are its content. The sources stay
   under `files/home/` so the mapping is easy to follow.
2. **Install hook** (`claude-statusline.yaml`): jq-merges
   `statusLine: bash ~/.claude/statusline/run.sh` into the agent's
   `~/.claude/settings.json`, keeping every other key.
3. **`run.sh`** tees the session JSON to the sandbox's own
   `sbx-claude-hook claude-status` (so the Docker Desktop app's session view keeps
   working) and renders `statusline.sh` in the terminal.

The statusline's runtime dependencies (`jq`, `curl`, `git`) ship in the `claude`
workload, and the kit declares `requires: ["claude", "jq"]`.

### Why it's built this way

- **The claude workload writes `~/.claude/settings.json` from scratch** in one of
  its own install hooks, including `permissions.defaultMode: bypassPermissions` and
  its own `statusLine` (the desktop-app forwarder). `requires: ["claude"]` makes our
  hook run after that one, and we merge rather than ship a file so those keys
  survive.
- **Install hooks run as root**, so the merge writes in place (`cat >`) instead of
  `mv`, which would leave a root-owned 0600 file the agent can't read.
- **Claude Code takes only one `statusLine` command.** Replacing the workload's
  forwarder outright would silence the desktop app, hence the `run.sh` tee.

> **Verify, don't assume.** After creating a sandbox, confirm both pieces landed:
>
> ```bash
> sbx exec <sandbox> -- sh -c 'ls -l ~/.claude/statusline/; jq .statusLine ~/.claude/settings.json'
> ```

## Apply it once

A local directory works as a v3 kit; sbx builds it with BuildKit when it creates the sandbox.

```bash
sbx run claude --kit /Users/john/code/jrhender/ai-agent-setup/sandbox-kits/claude-statusline
```

## Apply it by default

Add to `~/.zshrc` so every `sbx run claude` gets it:

```zsh
sbx() {
  if [[ "$1" == "run" && "$2" == "claude" ]]; then
    command sbx "$@" --kit /Users/john/code/jrhender/ai-agent-setup/sandbox-kits/claude-statusline
  else
    command sbx "$@"
  fi
}
```

## Update the vendored script

```bash
./setup.sh
```

Re-fetches the upstream `statusline.sh`, runs `sbx kit inspect` on the kit, and reprints the wrapper snippet. Kits are built when a sandbox is created, so the next new sandbox picks up the change.

## One-time runtime step

The status line reads usage / rate-limit data from Claude, so run `/login` inside the
sandbox once to authenticate.

## Test

```bash
bash test/test-settings-merge.sh   # verifies the jq settings-merge filter
sbx kit inspect .                  # resolves the v3 descriptor (validate doesn't take v3 source kits)
```

# Hermes Agent fixes

Portable patches for Hermes Agent. Each patch documents the upstream issue,
the version it was tested against, and how to apply it without disturbing
unrelated local changes.

## Preflight lock-busy + over-window request

**Upstream issue:** https://github.com/NousResearch/hermes-agent/issues/170623

**Tested against:** Hermes Agent v1.0.2 (2026.9.24), commit `750c82d8c6ea`.

**Files:**
- `agent/turn_preflight.py`
- `tests/agent/test_preflight_lock_busy_overflow.py`

### What it fixes

When another Hermes path holds the session compression lock and the request
already exceeds the model context window, the pre-API gate used to refund the
attempt and send the request anyway. The provider rejected it with
`HTTP 400: the prompt does not fit...`.

The patch ends the turn with a recoverable message, without calling the
provider and without marking the session as incompressible. Once the lock is
released, the next turn can fit or compact normally.

### Apply

```bash
git clone https://github.com/0xVirlx/hermes-agent-fixes.git
cd hermes-agent-fixes
./apply.sh ~/.hermes/hermes-agent
```

`apply.sh` first checks whether the patch is already applied and verifies the
patch context before changing anything.

Manual:

```bash
git -C ~/.hermes/hermes-agent apply --check /path/to/preflight-lock-busy-overflow.patch
git -C ~/.hermes/hermes-agent apply /path/to/preflight-lock-busy-overflow.patch
```

If upstream has drifted enough to conflict:

```bash
git -C ~/.hermes/hermes-agent apply --3way /path/to/preflight-lock-busy-overflow.patch
```

Restart the gateway so the process loads the new module:

```bash
hermes gateway restart --detach -y
```

### Verify

```bash
cd ~/.hermes/hermes-agent
python -m pytest \
  tests/agent/test_preflight_lock_busy_overflow.py \
  tests/agent/test_pre_api_compression_timeout_fits_window.py \
  tests/agent/test_preflight_lock_defer.py -q
```

Expected with this patch: `6 passed`.

### Operational note

This patch prevents the over-window 400. If your local model is a reasoning
model used for compression, configure an auxiliary compression route without
reasoning so summaries can finish and commit. The patch does not change the
compression model or route by itself.

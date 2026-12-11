# LibreChat on nixie

URL: https://ai.keidel.me — sign in through Authelia (two-factor authentication).
Local/password registration is disabled. SSO can provision accounts with a
`keidel.me` email address; other email domains are rejected by LibreChat.

The native NixOS service uses local MongoDB and Meilisearch. Model requests go
to the existing LiteLLM proxy on localhost. No additional public ports are opened.
There are deliberately **no backups** configured for this service yet.

## Supply the existing LiteLLM virtual key

Before the first deployment, edit the existing encrypted environment file from
your local repository checkout:

```sh
cd secrets
agenix -e librechat.env.age
```

Keep all existing entries (including the encryption and OIDC secrets) and add
this line, replacing the example with the real virtual key:

```dotenv
LITELLM_API_KEY=sk-your-virtual-key
```

Commit only the encrypted `secrets/librechat.env.age`, never the plaintext key.
Do not put it into `librechat.nix`, a chat message, or a command-line argument.
agenix decrypts it on nixie to `/run/agenix/librechat-env` (root-only); systemd
reads it before starting LibreChat under its own user. LibreChat does not receive
the LiteLLM master key and does not create or modify any virtual keys. No separate
file under `/var/lib/librechat-litellm` is needed.

LibreChat fetches models from LiteLLM's `/v1/models` endpoint using this virtual
key. The returned list replaces the configured defaults, so no separate model
allowlist needs to be maintained in LibreChat. LiteLLM enforces the key's model
permissions. Conversation titles use the currently selected model.

LibreChat requires a nonempty default list; `fallbackModels` in `librechat.nix`
is used only if discovery fails or returns no models:

- `chatgpt/gpt-6-luna` (default fallback)
- `github_copilot/claude-sonnet-4.6`

Discovery can only show what LiteLLM advertises. If `/v1/models` returns wildcard
routes rather than concrete model IDs, configure concrete models in LiteLLM
(in its configuration or UI) so the key advertises a useful model list. A wildcard
permission does not by itself enumerate every provider model. The fallback
entries do not bypass the virtual key's permissions.

## Deploy and check

After the configuration and new encrypted secrets have been committed and
pulled into the checkout on nixie:

```sh
sudo nixos-rebuild switch --flake .#nixie
sudo systemctl status librechat mongodb meilisearch
sudo journalctl -u librechat -n 100 --no-pager
curl --fail http://127.0.0.1:3080/
curl --fail http://127.0.0.1:7700/health
```

Visit the public URL, complete SSO, send a streamed request with each model, and
check conversation search. Add `LITELLM_API_KEY` before deploying; otherwise the
LiteLLM endpoint cannot authenticate. To rotate the key, edit the encrypted file
again and deploy. Changes to that encrypted file trigger a LibreChat restart.

The LiteLLM virtual key, app encryption/session secrets, OIDC client secret, and
Meilisearch master key are agenix-managed. The OIDC digest is registered with the existing
Authelia instance. Secrets were encrypted for the recipients in `secrets.nix`;
no existing encrypted secret files were changed.

Persistent data lives in `/var/lib/librechat`, `/var/db/mongodb`, and
`/var/lib/meilisearch`. Preserve the encrypted secret files and the original app
encryption keys if moving or restoring this instance.

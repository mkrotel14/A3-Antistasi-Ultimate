# Stonks Antistasi development rules

This repository is the Stonks fork of Antistasi Ultimate. Keep the upstream
project mergeable while adding Stonks-specific gameplay code.

## Repository remotes and branches

- `origin` is `https://github.com/mkrotel14/A3-Antistasi-Ultimate.git`.
- `upstream` is `https://github.com/Antistasi-Ultimate-Community/A3-Antistasi-Ultimate.git`.
- `unstable` tracks the upstream development branch.
- Put Stonks work on `stonks` or a focused `feature/<name>` branch, not directly
  on `unstable`.
- Before starting work, fetch both remotes and check the current branch.
- Keep feature commits focused so conflicts with future upstream merges are easy
  to review.

## Stonks code isolation

- Add new Stonks gameplay code under `A3A/addons/stonks/`.
- Use the `STK_` namespace for functions, variables, events, and config names.
- Register functions through the Stonks addon's own `CfgFunctions.hpp`.
- Use the addon's `config.cpp`, `script_component.hpp`, and XEH pre/post-init
  files for registration and startup.
- Integrate through CBA events and documented Antistasi functions where
  possible; do not duplicate or modify the existing Bazaar addon.
- If Stonks depends on another addon, declare that dependency in
  `requiredAddons[]` rather than relying on load order.
- Only edit existing Antistasi files when there is no clean addon hook. Keep
  such edits minimal and explain them in the commit message.
- Do not copy Bazaar, core, or other upstream modules into `stonks/`.

## Build and test

Run from the repository root:

```sh
hemtt check
```

Build a local test package from `A3A/`:

```sh
cd A3A
hemtt build
```

Test the resulting Stonks build on a separate test server before deploying to
the live Green Sea server. Never replace the live Workshop mod or campaign
save as part of a code test. Keep release signing separate from development
builds.

## Upstream synchronization

Use this workflow to bring in upstream changes:

```sh
git fetch upstream --prune
git switch stonks
git merge upstream/unstable
hemtt check
```

Resolve conflicts by preserving upstream behavior unless the conflict is an
intentional Stonks customization. Verify the Stonks addon after every merge.

## Safety

- Do not commit Steam credentials, server passwords, private keys, campaign
  saves, generated build output, or local Arma profile data.
- Do not update Workshop content or restart the live server unless explicitly
  requested.

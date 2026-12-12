# Roadmap: from personal system to something others can run

An honest list of what an experienced reviewer would flag today, in priority order.

## 1. One repository, version control and CI
- **Today:** code lives in several folders on one PC. Only some of it is in git, the bridge ships through local bundles, and there are no automated checks on push.
- **Next:**
  - Move it into one monorepo with `bridge/`, `autonomy/`, `media/`, `research/`, `installer/` and `docs/`.
  - Delete the `.bak` sprawl.
  - Add GitHub Actions on Windows: unit tests, the regression suites that need no GPU, and the sanitiser on every push.

## 2. Reproducible install: the selectable installer
- **Today:** setup is a long manual list ([SETUP.md](SETUP.md)), and paths are hard-coded to the author's drives.
- **Next:**
  - Put every path behind a single config file, with `<FRIENDS_ROOT>` and `<VAULT>` chosen at install time.
  - Build a **selectable Windows installer**: one download, then a checklist of components. Each checks its prerequisites and is optional.

  | Component | Installs | Needs |
  |---|---|---|
  | Core (required) | Bridge, conductor, `!ask`/`!do`/`!task`, secrets setup wizard | Python, Discord bot |
  | Local models | LM Studio route, 32k-context coder profile | LM Studio, GPU |
  | Cloud router | OmniRoute on loopback | Node.js, vendor accounts |
  | Obsidian tools | Vault mirror, `!vault`/`!clip`, defuddle + markitdown (pinned) | Obsidian |
  | Coaching | Footage ingest, transcription, heat maps, strat boards | FFmpeg, ~5 GB |
  | Paper trading | Pinned paper client, forward test, scheduled task | Alpaca paper keys |
  | Game Guard | Pause-while-gaming scheduled task | none |
  | Engineering loop | Frozen-task harness, regression suites | Python 3.12 |

  - The plan is a small graphical installer (an Inno Setup or WiX bundle) that calls one PowerShell/Python setup script per component. Each component's script is idempotent, so running it again repairs it, and it records what it installed so uninstall is clean. Secrets are typed into the wizard and written only to user environment variables.
  - Pin every Python dependency with lock files. The bridge's `requirements.txt` is unpinned today.

## 3. Fewer, clearer orchestration paths
- **Today:** there are four overlapping ways to run work: the controller loop, the ClawCodex worker, Odysseus overnight batches, and the conductor with `!task`.
- **Next:** one job model with one queue, state machine and ledger, and the workers as plug-ins. Retire the paths that are unused (the Odysseus gateway is currently offline).

## 4. Evaluation people can trust
- **Today:** frozen tasks with hidden tests and fresh evaluation, which is good, but the samples are 4-8 tasks.
- **Next:**
  - Build a public frozen benchmark of 50+ tasks, plus a held-out split.
  - Report confidence intervals and the cost and time per task.
  - Publish the harness so others can reproduce the numbers.

## 5. Gates that cannot be skipped
- Merge the pending fix that runs changed and new test files in the `!task` gate.
- Add a check that every new test file is registered in a suite.

## 6. Observability
- **Today:** logs are per component.
- **Next:**
  - Add one health page covering services, the queue, model availability, the last errors, and cost per day.
  - Publish a weekly summary to the vault.

## 7. Trading research
- Keep pre-registration.
- Publish each forward test's criteria *before* its results, and report failures as prominently as successes.
- No live money without a separate review.

## 8. Licence and contribution
- Choose a licence for Friends' own code, for example MIT or Apache-2.0, before publishing the source.
- Add CONTRIBUTING.md and a security policy.

# Rebuilding Friends on your own PC

> The Friends source code is being prepared for publication: it is being sanitised and its licence decided. Until
> it is released, this guide documents the exact environment, configuration and order of steps, so you can set up
> the same platform and follow along when the code lands.

## Quick start: the installer

Download this repository, then **double-click `installer\Install-Friends.cmd`**. A checklist window opens:

| Component | What it installs |
|---|---|
| Core (required) | Python 3.12, Git, the folder layout, Discord bot secrets (hidden prompts) and the bridge, once the source is available |
| Local models | LM Studio |
| Cloud router | Node.js LTS and OmniRoute (pinned, local folder) |
| Obsidian tools | Obsidian, your vault folder, and pinned defuddle and markitdown for `!clip` |
| Gameplay coaching | FFmpeg and the media environment (transcription, OCR, heat maps, strat boards) |
| Paper trading research | Alpaca **paper** keys (hidden prompts) |
| Game Guard | The pause-while-gaming scheduled task (needs the source) |
| MarketNode (Docker) | Docker Desktop |

- **Programs** come from winget, the official Windows package manager.
- **Python and Node packages** are pinned to exact versions, installed into their own folders, and never installed globally.
- **Secrets** go only into your user environment variables, never into files.
- **Re-running** is safe: it repairs what is missing.
- **Tick "Dry run"** to see what would happen without changing anything.

Command line:

```powershell
.\installer\Install-Friends.ps1 -Components core,obsidian -Root D:\Friends -Vault D:\Friends\Vault
.\installer\Install-Friends.ps1 -Components all -DryRun
.\installer\Install-Friends.ps1 -Uninstall        # removes what it added; keeps your vault and secrets folder
```

The rest of this guide is the same setup done by hand.

## 0. What you need

| | Author's setup | Minimum that works |
|---|---|---|
| OS | Windows 11 Pro | Windows 10/11 (scheduled tasks and AppContainer are Windows-specific) |
| GPU | 16 GB VRAM (AMD, Vulkan) | 8 GB for 7-14B local coders; cloud-only also works |
| RAM | 64 GB | 32 GB |
| Disk | Dedicated data drive (MarketNode data grows by tens of GB) | 100 GB free |
| Accounts | Discord, one or more AI vendors, Alpaca (paper) | Discord plus one model source |

Software:
- Python 3.12, plus Python 3.15 if you want to match the author's mixed setup;
- Node.js 22+;
- Git;
- LM Studio;
- Obsidian;
- FFmpeg;
- Docker Desktop (only for MarketNode);
- Claude Code CLI (optional, the strongest coder).

## 1. Folder layout

Pick a root, referred to below as `<FRIENDS_ROOT>`:

```
<FRIENDS_ROOT>\
  ProductionDev\discord-bridge   the bridge (BangleBip)
  AgentWorkspace\                conductor runs, task copies, briefs
  Tools\defuddle, Tools\markitdown   pinned converters (each in its own folder)
  Media\.venv                    media pipeline environment
  Secrets\                       optional secrets file; agents never read it
  <VAULT>\                       your Obsidian vault
```

## 2. Secrets as environment variables (names only)

Set these as **user** environment variables, never in the project folder:

| Name | What |
|---|---|
| `DISCORD_BOT_TOKEN` | Your bot's token |
| `DISCORD_ALLOWED_USER_IDS` | Your own Discord user ID; everyone else is ignored |
| `OMNIROUTE_API_KEY` | Key for your local router |
| `APCA_API_KEY_ID`, `APCA_API_SECRET_KEY` | Alpaca **paper** keys |
| `SECRETS_FILE` (optional) | Exact path of a secrets file, if you prefer a file |

Non-secret settings, all optional with defaults:
- `FRIENDS_VAULT`, `FRIENDS_BRIEF_ROOT`, `FRIENDS_TASK_ROOT`, `FRIENDS_CONDUCTOR_ROOT`;
- `FRIENDS_ASK_GATEWAY` (a loopback URL);
- `FRIENDS_DEFUDDLE`, `FRIENDS_MARKITDOWN`.

## 3. Models

1. Install LM Studio and download a coder model and a general model that fit your VRAM. The author measured gpt-oss-20b as the best local coder on its frozen tasks; see [RESULTS.md](RESULTS.md).
2. Load coders with a **32768** context. The 8192 default makes a multi-turn editing agent fail quietly.
3. Install OmniRoute (`npm install -g omniroute`). Connect the vendors you have and keep it on loopback. Name routes by role (`local`, `code`, `gpt`, `claude`, `gemini`).

## 4. Discord bot

1. Create an application and a bot in the Discord developer portal. Enable the **Message Content** intent.
2. Invite it to a private server that only you use.
3. Put the token and your user ID in the variables above.

## 5. Bridge

```powershell
cd <FRIENDS_ROOT>\ProductionDev\discord-bridge
py -3.12 -m venv .venv
.venv\Scripts\python.exe -m pip install -r requirements.txt
.venv\Scripts\python.exe -B -m unittest discover -s tests -p "test_*.py"   # expect all OK
.venv\Scripts\python.exe -m bridge.main
```

Then, in your private Discord server: `!ask hello`, then `!do summarise what you can do`.

## 6. Converters for `!clip`

```powershell
# defuddle: pinned, install scripts disabled, local folder (not global)
mkdir <FRIENDS_ROOT>\Tools\defuddle; cd <FRIENDS_ROOT>\Tools\defuddle
npm init -y; npm install --ignore-scripts defuddle@0.19.13 linkedom turndown
# markitdown: pinned, its own environment
py -3.12 -m venv <FRIENDS_ROOT>\Tools\markitdown\.venv
<FRIENDS_ROOT>\Tools\markitdown\.venv\Scripts\python.exe -m pip install "markitdown[pdf,docx,pptx,xlsx]==0.1.10"
```

## 7. Obsidian

1. Create a vault and point `FRIENDS_VAULT` at it. Friends writes only under `<VAULT>\Friends\`.
2. Optionally install the reviewed [obsidian-skills](https://github.com/obsidianmd/obsidian-skills) for your own agent.
3. Turn on the **Bases** core plugin to use the Clippings view.

## 8. Scheduled tasks (optional)

These run from the Windows Task Scheduler, as the logged-in user:

| Task | Schedule | Purpose |
|---|---|---|
| Bridge at logon | At logon, restart on failure | Keeps the bot up |
| Game Guard | Every 2 minutes | Pauses AI work while a game is running |
| Paper momentum | Weekdays, 1 minute after the forward test's entry time | Paper forward test |
| Storage report / manage | Daily | Disk usage, verified-duplicate cleanup |

## 9. Paper trading (optional)

Create an Alpaca **paper** account and put its keys in the two `APCA_*` variables. The paper client refuses any
host but the paper API, so live keys cannot place orders through it. Still, never give Friends live keys.

## 10. Check everything

- **Bridge:** all tests pass.
- **Engineering loop:** `python -B friends-autonomy/run-regression.py` gives one line per suite, and every suite should pass.
- **Discord:** `!vault test` returns matches from your vault, and `!clip https://example.com` creates a note in `Friends/Clippings`.

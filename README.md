# Guardian

Guardian `0.5.0-alpha.6` is a technical leadership skill for Orca sessions. It guides workers toward the simplest sufficient solution, coordinates their work, and leads proportionate review, validation, PR integration, and closeout.

## Installation

1. Get access to the private `JulianoTavaresDaSilva/Guardian-Skill` repository and clone the desired version using Git authenticated with GitHub.
2. Copy the entire [guardian](guardian/) directory, including `SKILL.md` and `references/`, to the skills directory documented by your agent.
3. Verify that the Orca CLI and the native `orchestration` skill are available. Use the installed discovery instructions to load the guide for your environment. See [Orca orchestration](guardian/references/orca.md).

## Usage

Open an Orca session in the project's main workspace. Follow Quick Start and verify that the agent loaded version `0.5.0-alpha.6`. The agent keeps the Guardian role for subsequent tasks in the session. See the [skill instructions](guardian/SKILL.md).

## Quick Start

### Step 1 — Activate Guardian

Start a new agent session in Orca and activate Guardian:

```text
Use the Guardian Skill and assume the Guardian role
for this project.
```

Wait for Guardian to confirm its activation.

### Step 2 — Example Session Configuration

Authorize worker selection and project operations according
to your available models, providers, and preferences.

Use the exact model IDs from your Orca catalog if required
by the installed orchestration guide.

The following is an example, not a mandatory configuration:

```text
I authorize you to autonomously select worker providers,
reasoning efforts, and models from the following:

- Gemini Hydrogen
- Gemini Helium
- Gemini Neon
- Claude Sonnet 5.5
- Claude Opus 5.5
- GPT Luna
- GPT Terra
- GPT Sol

Prefer Antigravity workers whenever technically appropriate
and quota is available, preserving Codex capacity for Guardian
operations. Codex workers remain available when justified.

I authorize Guardian to publish task branches to the existing
origin repository, create pull requests, merge them into main
and perform safe resource cleanup, subject to all applicable
repository and environment restrictions.

These authorizations remain valid throughout this session.
```

Customize the model list, provider preferences, and repository
authorizations according to your environment.

All Guardian Skill policies and applicable Orca and provider
restrictions remain in effect.

After Guardian confirms the authorization, provide your
project objective.

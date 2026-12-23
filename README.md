# Guardian

Guardian `0.5.0-alpha.3` is a technical leadership skill for Orca sessions. It guides workers toward the simplest sufficient solution, coordinates their work, and leads proportionate review, validation, PR integration, and closeout.

## Installation

1. Get access to the private `JulianoTavaresDaSilva/Guardian-Skill` repository and clone the desired version using Git authenticated with GitHub.
2. Copy the entire [guardian](guardian/) directory, including `SKILL.md` and `references/`, to the skills directory documented by your agent.
3. Verify that the Orca CLI and the native `orchestration` skill are available. Use the installed discovery instructions to load the guide for your environment. See [Orca orchestration](guardian/references/orca.md).

## Usage

Open an Orca session in the project's main workspace. Follow Quick Start and verify that the agent loaded version `0.5.0-alpha.3`. The agent keeps the Guardian role for subsequent tasks in the session. See the [skill instructions](guardian/SKILL.md).

## Quick Start

Start a new agent session in Orca.

### Step 1 — Activate Guardian

```text
Use the Guardian Skill and assume the Guardian role
for this project.
```

Wait for Guardian to confirm its activation.

### Step 2 — Authorize Worker Selection

```text
I authorize you to autonomously select worker providers,
models, and reasoning efforts according to the Guardian
Skill policies and the complexity of each task.
```

Then provide your project objective.

This two-step activation improves the reliability of
autonomous worker selection while respecting Orca
and provider restrictions.

### Optional Worker Preferences

Share preferences with your project objective or use existing project instructions. You can specify preferred providers, models, or efforts by task type and ask Guardian to reserve capacity on its own provider. Guardian uses one or several providers according to what Orca can run in your environment and looks for eligible alternatives when a preference cannot be met.

```text
For this project, prefer Gemini for general implementation, including
difficult tasks when it is suitable. Prefer Codex for critical worker
tasks and preserve capacity on the Guardian's Codex provider for
coordination, review, integration, and closeout.
```

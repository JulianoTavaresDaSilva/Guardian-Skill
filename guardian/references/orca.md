# Orca orchestration

Resolve the Orca executable for the session using the installed discovery instructions. Load the installed version's guides with `skills get orchestration` and, for workspace, agent, and catalog commands, `skills get orca-cli`. Reuse these readings for the same version. Consult only the relevant references and check commands and options with the installed `--help`.

Discover installed agents with `agent installed` and target models with `agent models --agent <id>`, using the workspace selector where applicable. Check the reasoning efforts supported for the chosen model and provider on that launch route. Discovery and dispatch use the capabilities of Orca and the target agent independently of Codex. Follow the installed guide's rules for explicit selection. Verify the effective agent, model, and reasoning effort in the launch receipt or session context, including when the route applies only its default. If the receipt omits fields, consult the available metadata in the worker's environment.

Create or resume a Run with `orchestration run-create` or `orchestration run-use`. Use `orchestration worker-start` within that Run to provision an Orca worktree or select an existing isolated one. Confirm the workspace, attempt, and dispatch delivery in the receipt. Use automatic dependencies when task completion alone can release the next step. Review the result before releasing a step that depends on your assessment.

Follow Orca events. Use `ask` and `reply` for questions and `send` with the dispatch ID to give feedback or resume a compatible session. `worker_done` records the task result. Use events and receipts to confirm session closeout and resource release. Consult `worker-show` or `worker-list` when the step requires it. Follow the action in the receipt and the installed closeout and recovery guides, including `worker-release` when applicable. Preserve attempt history and diagnostics and retain resources whose state or ownership is unclear.

After a failure or inconclusive response, check the attempt's state and follow Orca's recovery procedure. Use the attempt or request ID indicated in the receipt to avoid duplicate launches and messages.

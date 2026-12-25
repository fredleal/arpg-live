# Operations

Fred's job is to prepare good issues and review packages. The quality of the agent's day depends
mostly on the quality of the issues marked ready.

## Routine

| When | Who | What | Time |
| --- | --- | --- | --- |
| Evening before or morning | Fred | Mark 3 to 6 issues `agent:ready` after checking acceptance criteria and expected evidence | 10–20 min |
| When an issue is labeled or a PR is merged into `develop` or `night`; fallback in work hours (Mon–Fri) | Issue worker | Implements one ready issue per run, unless the WIP limit or the usage window is reached | — |
| During the day (optional) | Fred, phone | Answer `needs-info` questions | Minutes |
| 18:00 | Daily package task | Posts the package on "Agent diary"; a workflow forwards it to Discord `#agent-diary` | — |
| Free time | Fred | Review the package: merge, request changes or close | 30–60 min |
| Sunday | Fred + Claude (interactive) | Weekly retro and planning | 45 min |

## Labels

`agent:ready` → `agent:working` → `waiting-for-fred` (+ `pre-approved`, `blocked` or `needs-info`) → closed by merge.

No agent picks up an issue labeled `needs-info` or `blocked`. After you answer or unblock it, remove that label.

## The `review` check

It is red when the reviewer asks for changes or did not run, and then GitHub blocks the merge. Open the check to see why.

| Red because | What to do |
| --- | --- |
| The review asks for changes | The agent fixes the problem and pushes, and that starts a new review. If nothing happens in about 15 minutes, no agent is watching: ask Claude to fix that pull request |
| `godot-quality` failed, or `godot-build` was already red, so there was no review | The next push starts everything again. If you only run the failed check again, run `review` again after it passes |
| The reviewer did not run, for example at the limit of the subscription | After the limit renews, open the check and press **Re-run failed jobs** |
| The review is wrong | Write the reason in the description of the pull request, which the reviewer reads, and run the job again |
| It cannot wait | In Settings > Rules > Rulesets, take `review` out of the required checks of the branch, merge, and put it back |

A pull request from a fork gets no review and is not blocked.

## Agent task issue (required fields)

- **Goal:** one sentence.
- **Acceptance criteria:** verifiable list.
- **Expected evidence:** which scene to screenshot, which input to replay, which test.
- **Out of scope:** what not to touch.
- **Size:** S or M. L issues are split before they reach the agent.

## Agent prompts

The prompts for the two cloud scheduled tasks live in their own files so they stay versioned and
diffable, and so they survive a change of agent runtime. The schedule and trigger configuration lives
in the scheduled-task settings, outside this repository; the prompt is the part that belongs here.

| Task | Prompt | Trigger |
| --- | --- | --- |
| Issue worker | [`agent-prompts/issue-worker.md`](agent-prompts/issue-worker.md) | GitHub issue `labeled`; PR merged into `develop` or `night`; fallback every 2 h on weekdays, 08:00–18:00 |
| Daily package | [`agent-prompts/daily-package.md`](agent-prompts/daily-package.md) | Weekdays 18:00 |

When you change a prompt, change the file first and then paste it into the task, never the other way
around.

## Weekly retro

- **Metrics:** PRs opened, merged and rejected; average review time; days a usage limit was hit.
- **Adjustments:** a recurring mistake becomes a one-line rule in `AGENTS.md`.
- **Backlog:** break the next feature into S/M issues with the Agent task form.

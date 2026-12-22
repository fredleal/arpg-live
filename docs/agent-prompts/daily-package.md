# Prompt: daily package

Used by the Claude Code cloud scheduled task that runs on weekdays at 18:00. Its output is posted as
a comment on the pinned "Agent diary" issue, and `discord-notify.yml` forwards it to `#agent-diary`.

Kept in the repository for the same reason as the issue worker prompt: the schedule lives in the
scheduled-task settings, the prompt lives here.

```text
Build today's package for fredleal/arpg-live and post it as a comment on the pinned issue
"Agent diary". Include, newest first:
- PRs labeled pre-approved: title, link, one-line summary, the evidence image or GIF link.
- PRs labeled blocked: one-line reason.
- Issues labeled needs-info: the open question.
- Counts: issues attempted, PRs opened, CI failures, whether a usage limit was hit.
- The next 3 issues you would mark agent:ready, for Fred to confirm.
Keep it under 300 words. English only.
```

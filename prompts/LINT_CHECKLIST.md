# Prompt Lint Checklist

## For prompts/system.md

- [ ] Is it short enough to be always injected? (aim: compact, no essays)
- [ ] Does it contain only MUST/never/guardrail rules?
- [ ] No contradictory rules.
- [ ] Safety rules include: no sudo, confirm destructive ops, repo boundary.
- [ ] Coding rules are actionable (not vague).
- [ ] Any repo-specific rule is removed or clearly marked as "if repo uses ".

## For prompts/reference.md

- [ ] Contains examples and patterns (not strict rules).
- [ ] Examples are correct and minimal.
- [ ] Cross-platform warnings included where relevant (macOS vs GNU tools).
- [ ] No duplication of system.md rules (reference can point to them).

## Style / Maintenance

- [ ] Use consistent wording: MUST / SHOULD / MAY.
- [ ] Avoid "do everything" instructions.
- [ ] When adding a new rule, include a short reason or an example.
- [ ] Update prompt version header when behavior meaningfully changes.

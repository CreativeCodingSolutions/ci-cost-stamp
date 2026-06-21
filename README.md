# CI Cost Stamp ⚡💰

See what every GitHub Actions run costs — right on the PR or commit. Zero config, 30-second setup.

```yaml
name: CI Cost Stamp
on:
  workflow_run:
    workflows: ["*"]
    types: [completed]

permissions:
  pull-requests: write
  issues: write
  contents: read

jobs:
  stamp:
    runs-on: ubuntu-latest
    steps:
      - uses: CreativeCodingSolutions/ci-cost-stamp@v1
        with:
          github-token: ${{ secrets.GITHUB_TOKEN }}
```

Every CI run automatically gets a cost stamp:

> ✅ **CI Cost:** $0.14 (1m 42s on `ubuntu-latest`)
> *Workflow: [CI](https://github.com/...)*

## Why CI Cost Stamp?

GitHub Actions bills catch teams by surprise. AI agents generate 14x more commits than last year. Each commit triggers CI. Costs compound silently.

**The problem:** GitHub provides zero cost visibility per run. You find out at month-end when the bill arrives.

**The fix:** CI Cost Stamp tells you the cost of every run, right when it happens. See it on the PR before merging. Know what you're spending.

## Inputs

| Input | Default | Description |
|-------|---------|-------------|
| `github-token` | `${{ github.token }}` | GitHub token |
| `comment` | `true` | Post cost on PR/commit |
| `custom-rate` | auto | Override runner rate ($/min) |

## Runner Rates (auto-detected)

| Runner | Rate/min |
|--------|----------|
| ubuntu-latest | $0.008 |
| ubuntu-latest-4core | $0.032 |
| ubuntu-latest-8core | $0.064 |
| windows-latest | $0.016 |
| macOS (M1) | $0.08 |
| macOS (Intel) | $0.12 |
| macOS (3xlarge) | $0.24 |

## Examples

### Custom rate override

```yaml
- uses: CreativeCodingSolutions/ci-cost-stamp@v1
  with:
    custom-rate: "0.05"
```

### Comment only, no badge

```yaml
- uses: CreativeCodingSolutions/ci-cost-stamp@v1
  with:
    comment: true
```

## License

MIT

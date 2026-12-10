This repository is used to enforce atomic Markdown rules against course stage descriptions (e.g. `stage_descriptions/**/*.md`). It can be run:
- **Locally**: for quick checks while editing stage descriptions.  
- **In CI/CD**: where it integrates with other repos to lint only changed files in pull requests.

## ✨ Features

- **Atomic Markdown rules**: each rule lives in `rules/*.md` with front-matter and examples.
- **LLM evaluation**: rules are checked by OpenAI models (default: `gpt-6.2-sol`).
- **Deterministic output**: runner enforces strict JSON schema for each rule result.
- **CI integration**: checks only changed `stage_descriptions/**/*.md` files in PRs.
- **PR feedback**: posts a sticky comment with pass/fail results and suggested fixes.

## 🚀 Usage

### Install dependencies

```bash
bun install
```

### Run locally

Create a set of stage descriptions to lint in `stage_descriptions/`, then run:

```bash
bun run dev
```

You can also lint specific files:

```bash
bun run dev path/to/file1.md path/to/file2.md
```

### Environment variables

* `LLM_RULE_EVALUATOR_OPENAI_API_KEY` (required)
* `MODEL`
* `REPORT_PATH` (optional; write JSON report here)

Example:

```bash
MODEL=gpt-6.2-sol bun run dev stage_descriptions/02-blpop-timeout.md
```

## 🛠 Development

* Add new rules in `rules/`, each self-contained and unambiguous.
* Include **Good** and **Bad** examples and a **How to fix** section.
* Run locally before pushing:
  ```bash
  bun run dev stage_descriptions/example.md
  ```

## 💻 CLI Reference

```bash
--only <glob>                    limit scanned files, example: "stage_descriptions/**/base-*.md"
--model <name>                   default: gpt-6.2-sol
--report <path>                  default: reports/lint.json
--no-report                      skip writing the JSON summary
--format <md|html|pdf|all>       default: md
--out <path>                     base path for pretty reports, default: reports/lint
--show-pass-details              include rationale for passed rules in console and reports
--include-source                 embed source text in pretty reports
--expand-source                  expand embedded source by default in HTML
```
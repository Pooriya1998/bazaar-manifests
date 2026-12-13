# Bazaar App Manifest CI

[![CI](https://github.com/Pooriya1998/bazaar-manifests/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Pooriya1998/bazaar-manifests/actions/workflows/ci.yml)

A small, practical CI project that automatically validates app manifest files before they reach the `main` branch.

Each JSON file under `apps/` represents an application submitted for review. A malformed package name or invalid version requirement can interrupt that process, so this repository uses **GitHub Actions** to run the existing validation script whenever a change is pushed to `main` or a pull request targets `main`.

This project was completed as a hands-on exercise in the [Quera College CI/CD course](https://quera.org/college/landpage/29322/ci-cd).

## What the pipeline does

The workflow is defined in [`.github/workflows/ci.yml`](.github/workflows/ci.yml) and contains one job running on GitHub's `ubuntu-latest` hosted runner.

When a matching event occurs, it:

1. Checks out the repository using `actions/checkout@v7`.
2. Runs `bash scripts/check.sh` to validate all JSON manifests in `apps/`.
3. Prints the repository name and the first seven characters of the commit SHA.

The workflow is deliberately limited to these events:

| Event | Condition | Workflow |
| --- | --- | --- |
| `push` | Changes pushed to `main` | Runs |
| `pull_request` | PR targets `main` | Runs |
| `push` | Changes pushed to any other branch | Does not run |
| `pull_request` | PR targets a branch other than `main` | Does not run |

The final logging step uses GitHub's built-in environment variables rather than hard-coded repository or commit values:

- `GITHUB_REPOSITORY` — the repository in `owner/repo` format.
- `GITHUB_SHA` — the commit SHA associated with the workflow run; Bash extracts its first seven characters with `${GITHUB_SHA:0:7}`.

A successful run on `main` produced:

```text
Checked 3 manifest(s), found 0 error(s).
Checked Pooriya1998/bazaar-manifests at c56c53f
```

## Manifest validation

The validator in [`scripts/check.sh`](scripts/check.sh) checks every `*.json` file directly inside `apps/`. Each manifest is expected to contain the following fields:

| Field | Requirement |
| --- | --- |
| `package` | At least two dot-separated segments. Every segment must start with a lowercase English letter and may contain only lowercase letters, digits, and underscores. |
| `version_code` | A positive integer. |
| `min_sdk` | An integer greater than or equal to `21`. |

The script also verifies that each file contains valid JSON. If a manifest fails validation, the script reports the file and the failed rule, then exits with a non-zero status. GitHub Actions consequently marks the job as failed and does not proceed to the metadata-logging step.

For example, `ir.example.metro` is a valid package name, while `IR.Example.Quran` is rejected because package segments must start with lowercase letters.

> **Implementation note:** The current validator checks the values returned by `jq -r` using Bash patterns and numeric comparison. It does not separately assert that `version_code` and `min_sdk` are stored as JSON number types, so numeric-looking JSON strings may also pass. A strict schema/type check would be a useful next improvement if the manifest contract requires JSON numbers specifically.

## Repository layout

```text
.
├── .github/
│   └── workflows/
│       └── ci.yml
├── apps/
│   ├── ir.example.dictionary.json
│   ├── ir.example.metro.json
│   └── ir.example.weather.json
├── scripts/
│   └── check.sh
├── .gitignore
└── README.md
```

- `apps/` contains the application manifest examples.
- `scripts/check.sh` contains the validation logic.
- `.github/workflows/ci.yml` defines the automated CI pipeline.
- `.gitignore` excludes `submission.txt`, which is used for the course submission and must not be committed because it may contain an access token.

## Run the validation locally

The validation script requires Bash and `jq`. On GitHub-hosted Ubuntu runners, `jq` is already available.

From the repository root, run:

```bash
bash scripts/check.sh
```

To lint the workflow definition separately, install [actionlint](https://github.com/rhysd/actionlint) and run:

```bash
actionlint .github/workflows/ci.yml
```

## Verified GitHub Actions scenarios

The required scenarios were executed against the repository and are visible in the [Actions history](https://github.com/Pooriya1998/bazaar-manifests/actions).

| Scenario | Expected result | Recorded result |
| --- | --- | --- |
| Push the workflow to `main` | Successful validation | [Run #1 — success](https://github.com/Pooriya1998/bazaar-manifests/actions/runs/45739156243) |
| Push a change to `feature/add-quran-app` before opening a PR | No workflow run | No push-triggered run was created |
| Open a PR to `main` with package name `IR.Example.Quran` | Validation fails | [Run #2 — failure at `scripts/check.sh`](https://github.com/Pooriya1998/bazaar-manifests/actions/runs/45740651976) |
| Fix the package name to `ir.example.quran` and push again | Validation succeeds | [Run #3 — success](https://github.com/Pooriya1998/bazaar-manifests/actions/runs/45741228866) |

The failed run reported:

```text
ERROR: apps/ir.example.quran.json: package 'IR.Example.Quran' is not a valid Android package name
Checked 4 manifest(s), found 1 error(s).
```

After the package name was corrected, the PR run reported:

```text
Checked 4 manifest(s), found 0 error(s).
```

The test pull request, [#1 — Add Quran app](https://github.com/Pooriya1998/bazaar-manifests/pull/1), remains open, as merging it was not required for this exercise.

## Scope

This repository demonstrates **continuous integration for manifest validation**: event filtering, a hosted runner, repository checkout, shell-based checks, failure propagation, and commit-aware logging. It does not build a container image or deploy an application; those are outside the scope of this particular exercise.

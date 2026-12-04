# aoheyra-fuzz

Central fuzz repository for the aoheyra organisation. All fuzz targets and
their seeds live here; the code repositories contain no `fuzz/` directory and
no fuzz workflow.

## Schedule

Every Sunday at 00:00 IST (Saturday 18:30 UTC, GitHub cron `30 18 * * 6`) this
repository runs one job per fuzz crate. Each job splits 5,400 seconds of
libFuzzer time across its targets, at least 10 minutes per target, and uploads
crashes plus new corpus entries as artifacts when a run fails. A separate job
validates local documentation links and workflow syntax in the `aoheyra`
repository.

## Pull requests

Every pull request runs `pr-fuzz.yml`: one job per fuzz crate, each splitting
600 seconds (10 minutes) of libFuzzer time across its targets with the same
limits as the weekly run (`-rss_limit_mb=2048`, `-timeout=10`,
`-max_len=16384`, so inputs over 16 KiB are not covered by CI fuzzing). Crashes are
uploaded as the `pr-fuzz-findings-<crate>` artifact; no triage issue is opened
because the failing PR is the report. Both workflows call
`.github/scripts/run-fuzz.sh`, so the budget split cannot drift between them.
The script refuses a budget that is not a whole number of seconds or is
smaller than one second per target, because libFuzzer reads a zero time limit
as no limit.
A pull request that only changes Markdown, `docs/`, workflow YAML under
`.github/workflows/` or `LICENSE*` files at any depth does not start a PR fuzz run; changes
to `pr-fuzz.yml` or the runner script still do. YAML elsewhere, such as a
fixture, still runs the fuzzers.

## Crates

| Crate | Repository | Targets |
|---|---|---|
| `fuzz/ao-mesh-fuzz` | aoMesh | `packet_decode`, `engine_input`, `sync_frames` |
| `fuzz/ao-network-fuzz` | aoNetwork | `beacon_decode`, `frame_decode`, `reassembler_push` |
| `fuzz/ao-idents-fuzz` | aoIdents | `seal_decode_open`, `card_decode`, `signed_decode`, `group_decode`, `prekey_decode`, `handshake_read` |

Each crate pins the sibling revision it fuzzes in `Cargo.toml` and commits a
`Cargo.lock`. When a code repository changes its wire format or engine input
surface, update the pinned revision and the target in the same PR.

## Failure triage

A failed fuzz job opens one labelled issue per crate and run, with the run URL,
the last target started and the artifact name. The issue is assigned randomly
from the org members hardcoded in `weekly-fuzz.yml`; update that list when
membership changes. Re-running the same workflow does not create a duplicate
issue for the same run and crate. The default `GITHUB_TOKEN` is sufficient; no
repository secret is required.

## Adding or retiring a target

1. Add or remove the target source under the correct `fuzz/<crate>/fuzz_targets/`.
2. Add or remove the matching `[[bin]]` entry in that crate's `Cargo.toml`.
3. Add seeds under `fuzz/<crate>/seeds/<target>/` when a known-good input exists.
4. Update the table above and the docs issue in `aoheyra/aoheyra-docs`.
5. From `fuzz/<crate>/`, run `cargo +nightly fuzz run --fuzz-dir . <target> -- -runs=10000`
   locally before opening the PR. Each crate is its own fuzz project, so
   `--fuzz-dir .` is required: without it cargo-fuzz looks for a `fuzz/`
   subfolder and stops with "could not find a cargo project".

No repository secret is required: the scheduler runs entirely in this repository.

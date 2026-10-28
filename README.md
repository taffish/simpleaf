# simpleaf

Simpleaf orchestrates reference construction, piscem mapping, alevin-fry
quantification and ATAC processing. The upstream program and algorithms are
unchanged; TAFFISH supplies dependencies, offline configuration and a separate
resource installer. This is a tool, not a scientific acceptance workflow.

## Identity and contents

- Command: `taf-simpleaf`; tool package `0.32.0-r1`.
- Image: `ghcr.io/taffish/simpleaf:0.32.0-r1`.
- [Upstream v0.32.0](https://github.com/COMBINE-lab/simpleaf/releases/tag/v0.32.0):
  commit `b5b151b4d87aeaad1506245beee3269d88f2c7f5`.
- Native Linux amd64/arm64; CPU only.
- Packaging Apache-2.0; Simpleaf/piscem/alevin-fry/MACS3 retain BSD-3-Clause.

| Component | Fixed version / identity |
| --- | --- |
| Simpleaf | 0.32.0, official architecture-specific binaries |
| piscem | 0.24.0, source commit `b19ee697da41647d3636211dfd1c5b150661abcd` |
| alevin-fry | 0.19.0, source commit `1117219ec9cbd070293df0a329a37d9fc44be44a`; official zstd feature |
| MACS3 | 3.0.4, fixed PyPI source, pinned Python dependencies |
| Chemistry registry | v0.32.0 source snapshot; SHA256 `85d4ec8918f971787a28f59e05a037930f0090086bd7f406cbc3fc8d145ccc35` |
| Protocol estuary | `3476e9fceca173cf8f31e1b921bf4d6fb409eb3c`; offline workflow templates |

Release SHA256: amd64
`1cd6868b402b28c452b0a3a4a1ba4672cd5ad1800713a4895ebbaa68530c0d31`;
arm64 `7c8396d6859a88c0cf471cc927a342199b4be933c1042e95536234059019c30f`;
source `5ce35b117db0e4eca0d913d576626dbb3147601209fe6de48340a42871b9fe1b`.

Source-built piscem/alevin-fry use Rust 1.96.0 and locked dependencies. The
existing amd64 packaging adjustment enables locked packed-seq 5.0.0's scalar
feature for generic x86-64; arm64 retains generic ARM/NEON. No algorithm patch.
Notices/provenance are in `/opt/simpleaf/share`; compilers/build caches are excluded.
Base tags and apt/Cargo/PyPI availability can drift: pins/checksums verify identity,
not permanent availability. Missing assets require reviewed source/dependency
repair, not refreshed hashes or weakened tests.

## Scope and migration

Commands cover transcript/splici/spliceu/probe/feature indexing, RNA
quantification, multiplex/Flex, ATAC index/process with MACS3, chemistry
management, inspect/set-paths/refresh, Jsonnet workflows and native AnnData output.
Custom workflows can name executables outside this image; inspect them first.

- 0.31/0.32 require piscem >=0.24.0 and alevin-fry >=0.19.0 for RAD v2.
  Rebuild earlier indexes from source inputs; there is no in-place conversion.
- Flex defaults to per-probe counting before gene aggregation and excluded-probe
  decoys. Counts can change. `--gene-level --excluded-probes ignore` requests the
  earlier mode, not a promise of bit-for-bit scientific equivalence.
- `--compress` defaults to lz4; zstd and none are supported by this image.
- `--umi-edit-dist 0|1` controls correction; distance 1 with cr-like/cr-like-em
  is rejected for USA. `--dump-molecules` emits a Parquet table and `--probe-mtx`
  exposes probe counts where supported.
- Upstream raises fewer than two threads to two. Set explicit scratch/RAM limits.

GUI discovery checked the fixed README, Cargo features, documentation and
protocol-estuary boundary. There is no native GUI/browser service or GPU
requirement. AnnData/Matrix Market are formats, not dashboards. Quantaf is a
separate Nextflow predecessor, not an internal dependency. Downstream QC and
visualization/analysis environments are not bundled.

## Usage

```sh
taf update
taf install simpleaf
taf-simpleaf --help
taf-simpleaf -- --help
taf-simpleaf simpleaf inspect
taf-simpleaf simpleaf index --ref-seq transcripts.fa --output index-out \
  --threads 8 --tmp-dir scratch --ram-limit-gib 8
taf-simpleaf simpleaf quant --chemistry 10xv3 --index index-out/index \
  --reads1 R1.fastq.gz --reads2 R2.fastq.gz --t2g-map t2g.tsv \
  --unfiltered-pl barcodes.txt --output quant-out --threads 8
taf-simpleaf simpleaf multiplex-quant --help
taf-simpleaf simpleaf atac process --help
taf-simpleaf simpleaf workflow run --manifest workflow.json
```

Use explicit `simpleaf` before subcommands: automatic command mode otherwise
treats a leading `index` or `quant` as an executable. Companions are exposed by
`taf-simpleaf piscem --help`, `taf-simpleaf alevin-fry --help` and
`taf-simpleaf macs3 --help`. `taf install --from .` selects a local candidate.
Command mode reconstructs a shell command. Preserve inner quoting for an argument
containing spaces: `--output '"index out"'`; ordinary `--output "index out"` alone
does not preserve that second parsing layer. Use the same rule for input paths.

## Inputs and outputs

Reference FASTA/GTF/t2g must agree; paired FASTQ files and barcode/UMI geometry
must match the assay. Choose one permit-list/filter strategy. Multiplex can use
explicit `--cell-bc-list`, `--sample-bc-list`, `--probe-set` or prebuilt
`--index` and map. `--samples` selects registry IDs, not an arbitrary replacement.

Outputs include index metadata, RAD mappings, correction plans, matrices and
labels, optional AnnData/Parquet/probe matrices, ATAC fragments/peaks and provenance
logs. Tiny success proves packaging behavior, not biological accuracy.

## Resources and license boundaries

Small chemistry definitions and BSD workflow templates are bundled. Referenced
barcode/probe/sample payloads are not automatically covered by Simpleaf's BSD
license and are not redistributed here. The fixed registry names 10x/Visium permit
lists and Flex sample/probe sets by BLAKE3 identity and remote URL. Inspect a
selected entry with `taf-simpleaf simpleaf chemistry lookup --name 10xv3`.

The [Cell Ranger license](https://github.com/10XGenomics/cellranger/blob/main/LICENSE)
restricts covered material to internal use tied to rightfully acquired 10x products
or data and prohibits redistribution; the [10x software terms](https://www.10xgenomics.com/legal/end-user-software-license-agreement)
distinguish product-specific and other-software licenses. A public URL or a
third-party mirror is not unrestricted permission. Obtain vendor files through
your authorized distribution, retain notices and confirm the permitted users.
TAFFISH does not accept terms for you or provide a whole-vendor-catalog downloader.

Project-specific references and derived indexes remain explicit inputs. A fixed
file you may reuse can be installed independently with `simpleaf-resources`:
one ID/version, exact URL/size/SHA256, full notice and sharing scope. It supports
offline import and explicit HTTPS for eligible files; no implicit family download
or scientific selection. A registry BLAKE3 name is not a SHA256: record the
independent SHA256/size of the authorized original in the recipe.
Production vendor resources were not downloaded for synthetic packaging tests.

## Fixed resource installation

Recipe schema (replace the example values with a verified member):

```json
{
  "id": "chosen-permit-list-v1",
  "version": "1",
  "kind": "permit-list",
  "url": "https://provider.example/fixed-file.txt",
  "size": 123,
  "sha256": "REPLACE_WITH_64_LOWERCASE_HEX_DIGITS",
  "license": "EXACT_RESOURCE_LICENSE",
  "license_url": "https://provider.example/license",
  "attribution": "Required provider attribution and exact resource identity",
  "sharing": "personal"
}
```

Kinds: permit-list, sample-list, probe-set, reference. Sharing: personal, internal,
redistributable; the value must reflect permission, it does not grant it.
Supply the full notice separately. Exact size is mandatory, not guessed.

```sh
mkdir -p resources
TAFFISH_SIMPLEAF_RESOURCE_AUTO_MOUNT=0 taf-simpleaf simpleaf-resources \
  --resource-root resources/0.32.0 --recipe recipe.json \
  --source authorized-file.txt --license-file LICENSE.txt \
  --confirm-license --dry-run
# Review the plan, then repeat without --dry-run.
TAFFISH_SIMPLEAF_RESOURCE_AUTO_MOUNT=0 taf-simpleaf simpleaf-resources \
  --resource-root resources/0.32.0 --verify
```

Dry-run lists identity/source/size/terms/space with no writes or network.
HTTPS setup omits `--source`, adds `--allow-network` and wrapper
`TAFFISH_SIMPLEAF_ALLOW_NETWORK=1`. All installed members validate before adding
or reusing one. Corrupt siblings fail the root. Changed recipes need a new ID/root;
there is no force-overwrite/deletion. Failed attempts retain their own private
diagnostic stage outside the root; retry starts fresh. Old stages are never
deleted. The persistent lock inode is intentional: descriptor locks release on
exit. Do not unlink it while installation may be active.

Network timeout is bounded; there is no unchecked resume or mirror fallback.
For large files use a provider-aware resumable downloader, then offline import.
Space preflight reserves the payload plus 64 MiB; retained failed stages also use
space and need deliberate review. No general cache/stage cleaner is supplied.

## Administrator-once read-only sharing

Personal discovery: `~/.local/share/taffish/resources/simpleaf/0.32.0`;
then `/usr/local/share/taffish/resources/simpleaf/0.32.0`;
then `/opt/taffish/resources/simpleaf/0.32.0`.
Installation requires an explicit root. An administrator can install once with
`--system-wide` when recipes permit sharing, into a directory they own and users
cannot modify. New dirs/files are 0755/0644; existing parents are not chmodded.
Use tighter group access when terms require it. Synthetic root-once mechanism
tests are not a completed production/site installation.

For installation outside the current directory, the administrator must explicitly
bind its writable parent. Run from the directory containing the recipe, notice
and authorized source; choose only the active backend's variable:

```sh
P=/usr/local/share/taffish/resources/simpleaf
# Alternatively: P="$HOME/.local/share/taffish/resources/simpleaf"
# Or: P=/opt/taffish/resources/simpleaf
mkdir -p "$P"
export TAFFISH_DOCKER_RUN_ARGS="--volume='$P:/resource-install'"
export TAFFISH_PODMAN_RUN_ARGS="--volume='$P:/resource-install'"
export TAFFISH_APPTAINER_RUN_ARGS="--bind='$P:/resource-install'"
TAFFISH_SIMPLEAF_RESOURCE_AUTO_MOUNT=0 taf-simpleaf simpleaf-resources \
  --resource-root /resource-install/0.32.0 --recipe recipe.json \
  --source authorized-file.txt --license-file LICENSE.txt \
  --confirm-license --system-wide
unset TAFFISH_DOCKER_RUN_ARGS TAFFISH_PODMAN_RUN_ARGS TAFFISH_APPTAINER_RUN_ARGS
```

`TAFFISH_SIMPLEAF_RESOURCE_PATH` overrides discovery. The first existing root
is fully validated and exposed read-only as `/simpleaf-resources`; no cross-root
merging or member search. Select `/simpleaf-resources/<id>/data` explicitly in the
upstream command. Valid root aliases resolve physically; broken aliases and
member/file links fail. Automatic mounts reject `:` and `,` in source paths.
Host Python 3 performs the same offline checks as the container helper.
`TAFFISH_SIMPLEAF_RESOURCE_AUTO_MOUNT=0` disables discovery for setup/manual binds.

Installation requires Linux atomic no-replace rename. Unsupported Docker Desktop
host shares fail safely: install on Linux/native storage, copy the complete
verified root, then use it read-only. Do not replace this with unchecked overwrite.

## Backend and network usage

| Capability | Docker | Podman | Apptainer |
| --- | --- | --- | --- |
| Offline CLI | network none | network none | Linux --net --network none; site permission needed |
| Prepared resource | validated read-only volume | validated read-only volume | validated read-only bind |
| Explicit online setup | opt-in, persistent writable root | same | opt-in site network, persistent bind |
| GUI/GPU | N/A: no upstream requirement | same | same |

Select `TAFFISH_CONTAINER_BACKEND=docker`, `podman` or `apptainer`.
An Apptainer site without network-namespace support needs a supported environment;
do not silently disable isolation. Manual fallback requires a verified root,
physical absolute `R`, and `TAFFISH_SIMPLEAF_RESOURCE_AUTO_MOUNT=0`:

```sh
export TAFFISH_DOCKER_RUN_ARGS="--volume='$R:/simpleaf-resources:ro'"
# Or, for the selected backend:
export TAFFISH_PODMAN_RUN_ARGS="--volume='$R:/simpleaf-resources:ro'"
export TAFFISH_APPTAINER_RUN_ARGS="--bind='$R:/simpleaf-resources:ro'"
```

The inner quotes preserve spaces. A literal single quote needs appropriate
shell-token escaping; automatic discovery avoids these manual strings.
Fallback does not make a bad root valid.
If site bindings are disabled (for example `--no-mount bind-paths`) and explicit
online Apptainer setup has no DNS configuration, append
`--bind=/etc/resolv.conf:/etc/resolv.conf:ro` to its run arguments. Use the site's
approved resolver file; do not change host DNS. Offline mode stays disconnected.

Default `ALEVIN_FRY_HOME=/opt/simpleaf/home` is offline read-only configuration.
For Flex's writable derived probe-index cache, management or online commands,
initialize a new, empty host directory (keep networking off for local Flex):

```sh
mkdir simpleaf-home
taf-simpleaf cp -R /opt/simpleaf/home/. simpleaf-home/
# Choose/export only the selected backend's variable:
export TAFFISH_DOCKER_RUN_ARGS="--volume='$PWD/simpleaf-home:/simpleaf-home' --env=ALEVIN_FRY_HOME=/simpleaf-home"
export TAFFISH_PODMAN_RUN_ARGS="--volume='$PWD/simpleaf-home:/simpleaf-home' --env=ALEVIN_FRY_HOME=/simpleaf-home"
export TAFFISH_APPTAINER_RUN_ARGS="--bind='$PWD/simpleaf-home:/simpleaf-home' --env=ALEVIN_FRY_HOME=/simpleaf-home"
TAFFISH_SIMPLEAF_ALLOW_NETWORK=1 taf-simpleaf simpleaf chemistry refresh
```

Do not overwrite an existing populated home. Refresh follows upstream's moving
`dev` registry; native fetch/cache behavior, including weaker existing-file
checks, is not the fixed-resource helper's validated inventory. Reproducible runs
keep networking off and pass verified local files. Online Simpleaf requires a
custom persistent home; directly invoked dependencies/custom commands remain
user-controlled.

## Troubleshooting and verification

Missing data: supply local files or explicitly set up persistent resources.
Bad root: preserve it, inspect `--verify`, restore the affected member from your
verified original or choose a new root. Old index: rebuild with piscem 0.24.
Read-only configuration: bind a writable custom home. Promotion refused: use
supported Linux storage; do not weaken atomicity.

Local candidate validation on 2026-10-28 used the canonical app-root build
context and unchanged Action. Build-time and runtime identity checks share exact
version assertions for Simpleaf, piscem, alevin-fry and MACS3, including command
exit-status checks. Build-time validation stays limited to versions and imports;
full analyses run only in the independent runtime matrix.
Final uncompressed image sizes are 541,427,214 bytes
(amd64) and 521,079,298 bytes (arm64). Main retained content is the native CLI
closure, MACS3/Python runtime and offline registry/workflow seed, not build caches.

| Native runner | Exact offline smoke | Read-only and non-root smoke | Real wrapper |
| --- | --- | --- | --- |
| xjp Linux amd64, Docker | PASS | PASS | PASS |
| xjp Linux amd64, Podman | PASS | PASS | PASS |
| xjp Linux amd64, Apptainer | PASS, read-only SIF | ordinary-user SIF | PASS |
| Local ARM64, Docker | PASS | PASS | PASS, Linux-prepared resource fallback |
| Local ARM64, Podman | PASS | PASS | PASS |

Each direct matrix independently executes all 24 executable checks, the combined
exist check and all 10 manifest tests in fresh disconnected containers. Wrapper
checks additionally cover quoting, persistent home, real host outputs, prepared
read-only resources, invalid roots, interruption/recovery and idempotency. Explicit
HTTPS installation was tested with a fixed redistributable software-license file,
not a vendor biological resource. Root-once permissions used synthetic private
storage and two distinct ordinary UIDs.

Shared-filesystem metadata drift triggers at most three complete reopens/reads;
an unstable read is never accepted, and checksum mismatches are never retried.
On macOS Podman, recovery fixture mutations were also performed through the guest
on actual host binds to avoid asynchronous host-to-guest visibility artifacts.

ARM64 Apptainer is **not separately validated**. Scientific production acceptance,
complete production/vendor-resource installation, public CI/GHCR and post-publish
Index acceptance are not claimed. This is local candidate evidence, not proof
that the release has already been published. Full maintainer receipts are retained
in the Hub workspace under
`docs-for-codex/app-update-evidence/simpleaf-0.32.0-r1-20261028.MGiZsM`.

## Citation

See [upstream documentation and citation guidance](https://combine-lab.github.io/simpleaf/).
Bundled software and resource notices retain their own terms; Apache-2.0 only
describes the TAFFISH packaging.

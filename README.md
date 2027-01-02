# simpleaf

simpleaf generates count matrices from single-cell RNA sequencing reads and processes single-cell ATAC data.

simpleaf is developed by the [simpleaf project](https://combine-lab.github.io/simpleaf/). [TAFFISH](https://taffish.com) maintains this package and its container images.

> If you find TAFFISH useful in your research, please [cite our paper](https://doi.org/10.1093/bioinformatics/btag825).

**TAFFISH Tool** · `simpleaf` · `0.34.0-r1`

📖 **Usage guide** — See how to install and use this version on [TAFFISH Hub](https://taffish.github.io/en/apps/simpleaf/0.34.0-r1/).\
📦 **Container images** — Available on [Docker Hub](https://hub.docker.com/r/taffish/simpleaf) and [GHCR](https://github.com/taffish/simpleaf/pkgs/container/simpleaf).

**[Installation](#installation) · [Data and Databases](#data-and-databases) · [Quick Start](#quick-start) · [Usage](#usage) · [Inputs and Outputs](#inputs-and-outputs) · [Technical Details](#technical-details) · [Citation](#license-and-citation)**

## What's Included

Simpleaf 0.34.0 defaults to `simpleaf` for single-cell data processing. Select a program by name after the launcher.

- **Mapping and quantification** — `piscem` 0.26.0 and `alevin-fry` 0.21.0 are included.
- **Peak calling** — `macs3` 3.0.4 is included.
- **Resources** — `simpleaf-resources` manages separately supplied files and can download authorized resources. Supply your own reference and permitted barcode and probe files.

Networking is disabled by default. When enabled, even chemistry previews can download files. A successful `chemistry refresh --dry-run` deletes the entire `plist_dryrun` directory. Work in a disposable copy because cleanup can remove active files.

## Installation

New to TAFFISH? [Install TAFFISH](https://github.com/taffish/taffish-docs/blob/main/en/quick-start.en.md#install-taffish) and prepare a supported container backend first.

Container platforms: `linux/amd64`, `linux/arm64`.

```sh
taf update
taf install simpleaf 0.34.0-r1
```

## Data and Databases

<details>
<summary>Fixed resource installation</summary>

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
  --resource-root resources/0.34.0 --recipe recipe.json \
  --source authorized-file.txt --license-file LICENSE.txt \
  --confirm-license --dry-run
# Review the plan, then repeat without --dry-run.
TAFFISH_SIMPLEAF_RESOURCE_AUTO_MOUNT=0 taf-simpleaf simpleaf-resources \
  --resource-root resources/0.34.0 --verify
```

Dry-run lists identity/source/size/terms/space with no writes or network.
HTTPS setup omits `--source`, adds `--allow-network` and wrapper
`TAFFISH_SIMPLEAF_ALLOW_NETWORK=1`. All installed members validate before adding
or reusing one. Corrupt siblings fail the root. Changed recipes need a new ID or
root. There is no force overwrite. Leave the persistent lock file in place.
Its descriptor lock releases on exit.

If installation fails or stops, check the stage and target before retrying.

- Lock or space checks can fail before staging. The root may still be empty.
- During preparation and promotion, unpublished files stay inside a private
  `.0.34.0.simpleaf-stage-*` directory (0700) next to the root. The helper
  atomically moves only the complete inner member into the root without
  replacing anything. Bind the parent once. A separate mount at the root
  can prevent that rename even on the same device.
- After the rename, an interruption or output error may leave a complete
  member and possibly an empty private stage. Check the requested ID and run
  `--verify` as above on a nonempty library. Preserve the originals and
  investigate any integrity error. With valid contents, repeat the same
  install to reuse a matching member or start a fresh stage for a missing one.
  Retries leave old stages untouched.
- The 0.32.0-r1 installer could leave a readable stage (0755, files 0644)
  after a failed promotion. Check access to old `.*.simpleaf-stage-*`
  directories and restrict it before sharing any files. Upgrading leaves
  their contents and permissions unchanged.

Network timeout is bounded; there is no unchecked resume or mirror fallback.
For large files use a provider-aware resumable downloader, then offline import.
Space preflight reserves the payload plus 64 MiB; retained failed stages also use
space and need deliberate review. No general cache/stage cleaner is supplied.

</details>

<details>
<summary>Administrator-once read-only sharing</summary>

Automatic discovery searches in this order.

1. `~/.local/share/taffish/resources/simpleaf/0.34.0`
2. `/usr/local/share/taffish/resources/simpleaf/0.34.0`
3. `/opt/taffish/resources/simpleaf/0.34.0`

Installation requires an explicit root. An administrator can install once with
`--system-wide` when recipes permit sharing, into a directory they own and users
cannot modify. Ordinary users reuse the selected root read-only.
Published member directories and files use 0755 and 0644 even for personal
recipes. Existing parents keep their modes. Use a private parent for personal
data and restrict access to authorized groups for shared data. Synthetic root-once mechanism
tests are not a completed production/site installation.

Share only the verified version root read-only. Keep its parent private and
outside the consumer's working directory and mounts. On macOS, remounting
the parent under the same host account can make a different container UID
appear to own a 0700 stage and read its files. Use host access controls for
isolation. This test did not compare separate Mac accounts.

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
  --resource-root /resource-install/0.34.0 --recipe recipe.json \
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

</details>

## Quick Start

Use `transcripts.fa` and a fresh writable output directory. Check the cache notes before first use.

```sh
taf-simpleaf-v0.34.0-r1 simpleaf index --ref-seq transcripts.fa --output index-out  --threads 2
```

Check the index under `index-out/` before quantification.

## Usage

The install command below selects the published version. Check
`taf-simpleaf --version` before using the new options. To test a local
checkout, install it with `taf install --from .`.

```sh
taf update
taf install simpleaf
taf-simpleaf --help
taf-simpleaf -- --help
taf-simpleaf simpleaf inspect
taf-simpleaf simpleaf index --ref-seq transcripts.fa --output index-out \
  --threads 2
taf-simpleaf simpleaf quant --chemistry 10xv3 --index index-out/index \
  --reads1 R1.fastq.gz --reads2 R2.fastq.gz --t2g-map t2g.tsv \
  --explicit-pl barcodes.txt --output quant-out --threads 2 --resolution cr-like
taf-simpleaf simpleaf multiplex-quant --help
taf-simpleaf simpleaf atac process --help
taf-simpleaf simpleaf workflow run --manifest workflow.json
```

Use explicit `simpleaf` before subcommands: automatic command mode otherwise
treats a leading `index` or `quant` as an executable. Companions are exposed by
`taf-simpleaf piscem --help`, `taf-simpleaf alevin-fry --help` and
`taf-simpleaf macs3 --help`.
Command mode reconstructs a shell command. Preserve inner quoting for an argument
containing spaces: `--output '"index out"'`; ordinary `--output "index out"` alone
does not preserve that second parsing layer. Use the same rule for input paths.

### Backend and network usage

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

Do not overwrite an existing populated home. Chemistry refresh follows upstream's moving
`dev` registry; native fetch/cache behavior, including weaker existing-file
checks, is not the fixed-resource helper's validated inventory. Reproducible runs
keep networking off and pass verified local files. Online Simpleaf requires a
custom persistent home; directly invoked dependencies/custom commands remain
user-controlled.

### TAFFISH help

```sh
taf-simpleaf-v0.34.0-r1 --help
```

See [this release on TAFFISH Hub](https://taffish.github.io/en/apps/simpleaf/0.34.0-r1/) for the original help and, where available, structured guides, parameters and command previews.

## Inputs and Outputs

Reference FASTA/GTF/t2g must agree; paired FASTQ files and barcode/UMI geometry
must match the assay. Choose one permit-list/filter strategy. Multiplex can use
explicit `--cell-bc-list`, `--sample-bc-list`, `--probe-set` or prebuilt
`--index` and map. `--samples` selects registry IDs, not an arbitrary replacement.

Outputs include index metadata, RAD mappings, correction plans, matrices and
labels, optional AnnData, Parquet, probe matrices and cell calls, ATAC
fragments or peaks, and provenance logs. Tiny success proves packaging behavior, not biological accuracy.

#### Optional cell calling in 0.34.0

With `--call-cells`, `quant` and `multiplex-quant` run alevin-fry after
quantification. The previous 0.19.0 companion lacks this stage. The bundled
[alevin-fry 0.21.0](https://github.com/COMBINE-lab/alevin-fry/releases/tag/v0.21.0)
supports all eleven options. An old writable home may still point to older
tools. Start a fresh home and check `taf-simpleaf simpleaf inspect` and
`taf-simpleaf alevin-fry call-cells --help`.
Use `--unfiltered-pl` for `quant`. In the example above, replace
`--explicit-pl barcodes.txt` with `--unfiltered-pl unfiltered.txt` using the
appropriate unfiltered list. Add `--call-cells --anndata-out` and choose a
new output directory. For multiplex runs keep the required cell and sample
inputs. Every `--call-cells-*` option requires `--call-cells`.

- `--call-cells-method` selects `joint` (the bundled default), `emptydrops`
  or `zipf-bhatt`. See the native help for method-specific behavior.
- `--call-cells-fdr`, `--call-cells-min-rescue-umis` and
  `--call-cells-min-rescue-h2` set rescue thresholds.
  `--call-cells-no-prune` and `--call-cells-no-rescue` disable those steps.
  `--call-cells-no-per-sample` disables automatic sample stratification.
- `--call-cells-use-nuclear-fraction` requires USA counts to have an effect.
  Check `usa_mode` and `summary.nuclear_fraction_used` in `call_cells.json`.
  A recorded request alone does not establish use. Even a small USA
  matrix can skip the relevant pruning and rescue paths.
- `--call-cells-force` overrides the protection against prefiltered input.
  It cannot restore missing rows. Review warnings even on success.

Check `af_call_cells/cell_calls.tsv` (the `IsCell` column),
`called_barcodes.txt` and `call_cells.json` under the same directory.
`--call-cells-write-filtered-mtx` writes the selected rows under
`af_call_cells/alevin/`. `--anndata-out` also enables that matrix and
keeps the original `af_quant/alevin/quants.h5ad`. With called rows it adds
`af_call_cells/alevin/quants.h5ad`. Probe-level AnnData, when requested,
stays with the original quantification. Zero calls skip filtered AnnData
conversion. Reusing an output directory can leave a stale H5AD in place.

Check the exit status, call count, warnings and output paths in
`simpleaf_quant_log.json` or `simpleaf_multiplex_quant_info.json`. A failed
late stage can leave the original H5AD and an early multiplex report.
Preserve the partial output for diagnosis and retry in a new directory.

#### Chemistry detection and in-memory processing

```sh
taf-simpleaf simpleaf chemistry detect -1 R1.fastq.gz -2 R2.fastq.gz \
  --whitelist-dir lists --json
taf-simpleaf simpleaf quant --chemistry auto --tchem-whitelist-dir lists \
  --index index-out/index --reads1 R1.fastq.gz --reads2 R2.fastq.gz \
  --threads 2 --t2g-map t2g.tsv --explicit-pl barcodes.txt \
  --resolution cr-like --output auto-out
```

Use regular paired short-read files for auto mode. Simpleaf samples the first
pair of input files. Review the `simpleaf` verdict, confidence, route and
`swapped` fields even on exit 0. A successful detection report can say
`no_match`. On that result only, `chemistry detect --blind-discover` can add
experimental suggestions for paired data. It does not choose a chemistry for
quantification. Auto mode normally requires High confidence. Opt in to Medium
only after checking the report with `--auto-allow-medium` on `quant`.
Review `auto_detect` in `simpleaf_quant_log.json` for the decision and read order.
A layout match alone is insufficient. Auto quantification can reject a
library classified as a tag or amplicon, including highly repetitive test
inputs. For intentional feature libraries use a compatible reference and an
explicit known chemistry. Fixed layouts map directly. Supported complex
layouts such as BD Rhapsody use
`piscem map-sc --seqproc-geom` and any required `--seqproc-bind` maps.

The [detection file manifest](https://github.com/Tussl-Co/TusslChemistry/blob/258fcefe1c3305086084a05bce71b508076a0cf3/data/lists.tsv)
gives the expected file names, lengths, counts, normalization, SHA256 and terms.
Put all 23 required, authorized plain-text lists together in `lists/`. Allow
about 329 MB for those files before packing or temporary downloads (328,629,678
bytes calculated with one LF per barcode). Only `10x_flex_v1_permit.txt` is
optional. Without it, detection skips the 10x Flex v1 layout. The explicit
directory is read locally and can be mounted read-only. A quantification
permit list and a chemistry detection directory serve different purposes.

Without an explicit directory, detection can fetch **all missing required
lists** from providers or mirrors, check normalized downloads, reuse local files
and create `.packed` caches in `$ALEVIN_FRY_HOME/tchem_whitelists/`. Read the
[exact sources and fallback rules](https://github.com/COMBINE-lab/simpleaf/blob/766bc6ae26b8a3f101ba6a4f3b660a239f6ed54b/src/utils/tchem_utils.rs)
before allowing access. Controlled environments should prepare verified local
files and keep networking off. Complex layouts additionally need the writable
home described below, even with an explicit detection directory. Simpleaf
materializes its bundled scripts under `seqproc/` and per-segment resources
under `plist/`. Check the [matching chemistry entry](https://github.com/COMBINE-lab/simpleaf/blob/766bc6ae26b8a3f101ba6a4f3b660a239f6ed54b/resources/chemistries.json)
for each script, URL, checksum, extraction and map type. Previously cached
files can be reused without rechecking their identity. Independently verify
them or start a clean, separate home. The native downloader contacts the
listed data hosts. Detection and mapping read your supplied FASTQs locally.

#### Index reuse and ATAC fragments

Build each `index` in a fresh directory. Even without `--overwrite`, Simpleaf
can replace `index_info.json` before piscem rejects an existing index. The old
index can then sit beside metadata for a different input. After a failed retry,
restore the entire original directory or rebuild elsewhere. Simpleaf records
`--keep-duplicates` in `args.keep_duplicates` but does not pass it to piscem.
Check the build command in `index/simpleaf_index.json` and verify the indexed
identifiers independently before relying on duplicate retention.

Check fragment output from `atac process --reads` before calling peaks.
In offline single-end ATAC tests, mapped reads and exact barcode matches still led to zero BED rows with exit 0. Inspect af_process/map.bed or decompress map.bed.gz and count rows. Use paired mode only with genuine mates. Otherwise verify a separate single-end analysis before relying on fragment counts.

#### Probe-level output

`index --probe-csv probes.csv` preserves the input as `index/probe_set.csv`
and records `probe_set_file` in `index/simpleaf_index.json`.
`multiplex-quant --probe-mtx --anndata-out` on a per-probe reference writes
`af_quant/probe_set.csv`, `af_quant/alevin/quants.h5ad` and
`af_quant/alevin/probe_quants.h5ad`. Check HDF5 data, gene and probe labels,
the original probe columns in `var`, and the paths and conversion times in
`simpleaf_multiplex_quant_info.json`. The writer uses standard deflate for
compressed arrays. An older index without its CSV needs the matching original
`--probe-set probes.csv` alongside `--index` for this combination. A mismatched
CSV with the same probe IDs can silently mislabel output. Verify the original
file's digest before reuse. The probe matrix conflicts with `--gene-level` and
`--usa`. Preserve original inputs and use a fresh output path.

## Technical Details

Release: [v0.34.0-r1](https://github.com/taffish/simpleaf/tree/v0.34.0-r1) · [Package manifest](https://github.com/taffish/simpleaf/blob/678dac3dba4278e43afecb72a547dfcc7c5ceaae/taffish.toml) · Image: `ghcr.io/taffish/simpleaf:0.34.0-r1`

<details>
<summary>Package overview</summary>

Simpleaf orchestrates reference construction, piscem mapping, alevin-fry
quantification and ATAC processing. The upstream program and algorithms are
unchanged; TAFFISH supplies dependencies, offline configuration and a separate
resource installer. This is a tool, not a scientific acceptance workflow.

</details>

<details>
<summary>Identity and contents</summary>

- Run `taf-simpleaf` from tool package `0.34.0-r1`.
- The image is `ghcr.io/taffish/simpleaf:0.34.0-r1`.
- [Upstream v0.34.0](https://github.com/COMBINE-lab/simpleaf/releases/tag/v0.34.0):
  commit `766bc6ae26b8a3f101ba6a4f3b660a239f6ed54b`.
- Native Linux amd64/arm64; CPU only.
- Packaging Apache-2.0; Simpleaf/piscem/alevin-fry/MACS3 retain BSD-3-Clause.

| Component | Fixed version / identity |
| --- | --- |
| Simpleaf | 0.34.0, official architecture-specific binaries |
| piscem | 0.26.0, source commit `315c415df1914d4e4bda055df30dc33eaf3589d1` |
| alevin-fry | 0.21.0, source commit `6a393dbe4f9abe0a8fc075e4d0aeb7c08f8abc8e`; official zstd feature |
| MACS3 | 3.0.4, fixed PyPI source, pinned Python dependencies |
| Chemistry registry | v0.34.0 source snapshot with SHA256 `6e43b885f883ae5b3891866e1478cc2b60d6e9a92b4cff60cd4209efebc635e3` |
| Protocol estuary | [18 text files](docker/protocol-estuary.sha256) from `3476e9fceca173cf8f31e1b921bf4d6fb409eb3c`, including templates and license |

| Simpleaf release archive | SHA256 |
| --- | --- |
| Linux amd64 | `a56f7a1a1711ae823bd6ae89fe7e37e494395fce51da3926fb2aead379802a51` |
| Linux arm64 | `b4c4a103f25a5cb9ebffd8e60ae08b607a621ccc07dfa917bd5dffdc24920c70` |
| Source | `770543a6c4c7443d1ee82a87bdb31510b4224a647a687813de3ec7564969b44b` |

Source-built piscem/alevin-fry use Rust 1.96.0 and locked dependencies. The
amd64 build enables only the scalar feature on the extra locked packed-seq
5.1.1 dependency for generic x86-64. Its optional default rand dependency
would change the upstream lock. ARM64 retains generic ARM/NEON. Both builds
keep the upstream algorithms and the seqproc and rapidgzip features.
Notices/provenance are in `/opt/simpleaf/share`; compilers/build caches are excluded.
Base tags and apt/Cargo/PyPI availability can drift: pins/checksums verify identity,
not permanent availability. Missing assets require reviewed source/dependency
repair, not refreshed hashes or weakened tests.

See [dependency notices](docker/THIRD-PARTY-NOTICES.txt) for tussl-chemistry
0.1.0 (Apache-2.0), seqproc 0.2.0 and piscem-rs 0.14.0 (BSD-3-Clause), and
packed-seq 5.1.1 (MIT). The image includes these notices under
`/opt/simpleaf/share/licenses`. Tussl includes limited NCBI RefSeq and GENCODE
44 sequences for recognition. Supply the reference for your own analysis.
[Additional library licenses](docs/dependency-licenses.txt) cover roers
0.6.0, grangers 0.7.0, af-anndata 0.6.0, anndata 0.9.0 and polars 0.55.2.

</details>

<details>
<summary>Scope and migration</summary>

Commands cover transcript/splici/spliceu/probe/feature indexing, RNA
quantification, multiplex/Flex, ATAC index/process with MACS3, chemistry
management, inspect/set-paths/refresh, Jsonnet workflows and native AnnData output.
Custom workflows can name executables outside this image; inspect them first.

- 0.31–0.34 require piscem >=0.24.0 and alevin-fry >=0.19.0 for RAD v2.
  Rebuild earlier indexes from source inputs in a new directory. This package
  uses piscem 0.26.0 for in-memory seqproc support. Keep its new
  `piscem_idx.checksums.json` with the other index files. On an integrity
  failure, restore the entire original index or build a fresh copy.
  Mapping checks the files it loads. For example, a small index with both
  dictionary formats can use `tiny` and leave the `sshash` files unread.
  Verify the whole inventory separately before moving or sharing an index.
- Use a fresh output path for each command. `index --overwrite` can replace
  files, and failed commands can leave partial directories. Preserve sources
  and check the exit status, final logs, labels and matrix contents. Matrix
  order can vary across runs. Match barcodes and feature labels before
  comparing counts.
- Reinstall fixed resources under a new 0.34.0 root. Automatic discovery skips
  the previous version's location. Explicit use of a 0.33.0 inventory fails
  its version check. Keep the old root and its notices intact.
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

</details>

## Troubleshooting

### Troubleshooting and verification

Missing data: supply local files or explicitly set up persistent resources.
Bad root: preserve it, inspect `--verify`, restore the affected member from your
verified original or choose a new root. Rebuild old indexes with piscem 0.26.
Read-only configuration: bind a writable custom home. Promotion refused: use
supported Linux storage; do not weaken atomicity.

Packaging tests use synthetic inputs and disposable directories. The checks
cover a default and a reversed read order, explicit and automatic chemistry,
direct and in-memory processing, missing resources, damaged index files,
probe metadata, filtered output and recovery. Matrices are compared by
their row and column
labels because output order can change. A separate reader checks both
raw and filtered H5AD data against the exported matrices and compares
molecule tables with the corresponding labels and counts. The examples
validate software behavior only. Verify results independently for your assay.

The local candidate passed its offline manifest checks and wrapper tests
on native amd64 with Docker, Podman and Apptainer, and on native arm64
with Docker and Podman. The Apptainer test used a read-only SIF converted
from the same amd64 Docker export. Additional option variants were tested
on Docker. Site networking, filesystem support for atomic promotion and
permission to use external vendor files remain local prerequisites.

## License and Citation

TAFFISH packaging: `Apache-2.0`.

Upstream license information: BSD-3-Clause.

### Resources and license boundaries

The image includes the chemistry definitions and workflow source files.
The barcode translation table, permit lists, probe sets and sample lists
remain external. Check permission for each file separately from the software
license. The fixed registry names 10x/Visium permit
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

#### Protect the chemistry registry

Back up the full `ALEVIN_FRY_HOME` and test changes in a disposable writable
copy. Keep networking off for local use. The following behavior comes from
Simpleaf itself. The separate `simpleaf-resources --dry-run` prints an install
plan without writing files or using the network.

- If `chemistries.json` is missing, `chemistry lookup`, `add`, `remove` and
  `clean` (when `plist/` exists) can download it into the home. This includes
  removal and cleanup previews. Check the registry and local paths first.
  A missing local `add --from-json` file can trigger a registry download to
  that path. Review imported URLs. Both imported definitions and
  `add --remote-url` can fetch a permit list during registration.
- `chemistry add` replaces an existing entry when given a higher version.
  It drops the entry's `sample_bc_list` and `probe_sets`. Even if the input
  contains both fields, `add --from-json` can exit 0 after creating or replacing
  an entry without them. Equal or lower versions are skipped. Compare the
  written entry in `chemistries.json` with the original. `chemistry lookup`
  does not display either field.
  A later `multiplex-quant` run that relies on the registry can fail to find
  the sample barcode list or a probe set even when the files are still on disk.
  Restore the full home from backup or pass the verified sample list and its
  orientation with `--sample-bc-list` and `--sample-bc-ori`. Also provide the
  original probe CSV with `--probe-set` or a matching prebuilt `--index`.
  Older indexes may still need the original CSV for probe output as
  [described above](#probe-level-output).
- `chemistry refresh --dry-run` contacts the registry and can write a missing
  registry into the actual home. It copies files into `plist_dryrun/` and
  deletes that entire directory on success, including any pre-existing files.
  Failure can leave copies behind. Keep that path free. A real refresh can
  also merge legacy definitions and rename the old registry to a backup.
- `chemistry remove --name` and a single `chemistry fetch --name` use regular
  expressions. A short name can select several definitions. An empty remove
  pattern can erase them all. Use nonempty, anchored patterns and check every
  match with `--dry-run`. A fetch preview can create `plist/` even if the
  registry is missing and the command fails.
- `chemistry clean --dry-run` lists candidates without deleting them. Check
  nested references by hand. A file used only by `sample_bc_list.plist_name`
  may appear unused and be deleted by `chemistry clean`, breaking a later
  `multiplex-quant` run. Skip cleanup if any listed file is needed. Restore
  the verified originals before reuse.

#### Workflow templates and the translation table

The build downloads only the pinned text files from
[protocol-estuary](https://github.com/COMBINE-lab/protocol-estuary/tree/3476e9fceca173cf8f31e1b921bf4d6fb409eb3c)
and checks each SHA256. The installed manifest is
`/opt/simpleaf/share/doc/simpleaf/protocol-estuary.sha256`. Run `workflow list`
and `workflow get` offline with the bundled home or a fresh copy. Review any
manifest before executing it. Commands in a template can use the network
and modify outputs.

- This build excludes `resources/translation_3M-february-2018.txt.gz`.
  This table maps barcodes and is distinct from the permit lists. Earlier
  images and existing homes may include it under
  `protocol-estuary/protocol-estuary-main/` or in `protocol-estuary.zip`.
  Upgrading leaves local copies intact. Keep old caches private and check
  access, retention and sharing rights before reusing or copying them.
- Native `workflow refresh` requests the full, changing upstream `main.zip`
  and unpacks it with overwrite enabled in the selected home. The same
  download can occur during list, get, patch or template evaluation if
  `protocols` or `utils` is missing. This can reintroduce the table and
  replace templates. To restore the pinned set, copy the image home into
  a new empty directory as shown below. Keep networking off.
- The `10x-feature-barcode-antibody`, `10x-feature-barcode-crispr` and
  `10x-feature-barcode-antibody+crispr` templates call `wget` for the table
  from the upstream `main` branch at the translation step. They do not
  select a cached copy. That step needs network access and writes into
  the output tree before backing up and replacing a barcode file.
  Preserve originals. Confirm download, use and sharing rights first.
  For offline work, use `taf-simpleaf simpleaf workflow run --manifest workflow.json`
  with a reviewed local manifest whose commands use only verified, authorized
  local files. The wrapper does not rewrite template URLs or supply a
  translation-table option.

### Citation

See [upstream documentation and citation guidance](https://combine-lab.github.io/simpleaf/).
Bundled software and resource notices retain their own terms; Apache-2.0 only
describes the TAFFISH packaging.

### Citing TAFFISH

Han K et al. [TAFFISH: shell-native command-level reproducibility for bioinformatics](https://doi.org/10.1093/bioinformatics/btag825). *Bioinformatics*. 2026;42(12):btag825.

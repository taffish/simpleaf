simpleaf 0.34.0-r1
Usage: taf-simpleaf simpleaf <subcommand> [options]
  Wrapper --help, --version, --compile (preview). Upstream taf-simpleaf -- --help.
  Keep "simpleaf" before subcommands. Quote spaces twice as in --output '"index out"'.

Local examples
  taf-simpleaf simpleaf index --ref-seq transcripts.fa --output index-out --threads 2
  taf-simpleaf simpleaf quant --chemistry 10xv3 --index index-out/index \
    --reads1 R1.fastq.gz --reads2 R2.fastq.gz --output quant-out \
    --threads 2 --t2g-map t2g.tsv --explicit-pl barcodes.txt --resolution cr-like
  Use fresh outputs. Index --overwrite can replace files. Even without it a failed
  retry can pair an old index with new index_info.json. Rebuild pre-0.24 indexes.
  --keep-duplicates never reaches piscem. Check IDs and the full index before sharing.
  Quant writes RAD, matrices, labels and logs. --dump-molecules adds Parquet.
  Compare counts by labels. Order can vary. USA cr-like/cr-like-em reject --umi-edit-dist 1.

Optional cell calling for quant and multiplex-quant
  Add --call-cells. For quant switch --explicit-pl to --unfiltered-pl.
  --call-cells-force bypasses checks. Review af_call_cells/cell_calls.tsv and call_cells.json.
  --call-cells-use-nuclear-fraction needs USA. Check summary.nuclear_fraction_used.
  --anndata-out keeps af_quant H5AD. Zero calls skip filtered H5AD. Use a fresh path.
  Failures can leave a full H5AD and early multiplex log. Check exit and call count.

Chemistry
  taf-simpleaf simpleaf chemistry detect -1 R1.fastq.gz -2 R2.fastq.gz --whitelist-dir lists --json
  Supply 23 authorized lists (README). Omitting the directory may trigger downloads.
  Check verdict and confidence even on exit 0. --blind-discover tries inference on
  no_match. For quant --chemistry auto --tchem-whitelist-dir lists use regular
  files and check auto_detect. Auto RNA quant can reject a matching tag library.
  Use explicit feature settings. Complex layouts need a writable home for seqproc.
  taf-simpleaf simpleaf chemistry lookup --name 10xv3
  Back up the full home and work in a disposable copy. If the registry is missing,
  lookup, add, remove and clean (with plist/) may download it even in previews.
  Check add --from-json paths and URLs. Imports and --remote-url can fetch lists.
  add replaces older entries and drops sample_bc_list and probe_sets even when
  --from-json creates or replaces an entry successfully. Check chemistries.json.
  lookup hides both fields. For multiplex-quant restore the backup or supply the
  verified sample list and orientation plus the original probe CSV or matching index.
  refresh --dry-run contacts upstream and can install a missing registry. It uses
  plist_dryrun/. Success deletes that entire directory. Failure may leave files.
  Preview anchored regexes. One fetch name can match many. Even fetch --dry-run
  can create plist/. An empty remove pattern can erase every definition.
  clean --dry-run can list an active sample_bc_list.plist_name. Skip clean if
  needed files appear. Deletion can break multiplex-quant. Restore from backup.

Other tasks
  taf-simpleaf simpleaf multiplex-quant --help
  Flex --probe-mtx --anndata-out adds probe_quants.h5ad beside quants.h5ad.
  For older indexes use the original --probe-set CSV. Wrong CSVs can mislabel probes.
  taf-simpleaf simpleaf atac process --help
  Single-end ATAC can exit 0 with an empty BED. Count rows or use genuine pairs.
  taf-simpleaf simpleaf workflow run --manifest workflow.json
  Offline templates omit the translation table. Old homes may retain it. Native
  workflow refresh or missing templates can fetch the full archive. 10x antibody,
  CRISPR and combined templates use wget for the table even if cached. Check rights
  before fetching or sharing. Review local-only manifests before running.

Local and shared resources
  Supply your genome and authorized permit, sample and probe files (README).
  TAFFISH_SIMPLEAF_RESOURCE_AUTO_MOUNT=0 taf-simpleaf simpleaf-resources \
    --resource-root resources/0.34.0 --recipe recipe.json --source authorized-file.txt \
    --license-file LICENSE.txt --confirm-license --dry-run
  Remove --dry-run to install. --system-wide needs a shareable recipe. Keep old
  roots. Reinstall originals under 0.34.0. Set TAFFISH_SIMPLEAF_RESOURCE_PATH
  or search ~/.local/share, /usr/local/share, /opt/taffish. Broken roots fail.
  Select /simpleaf-resources/<member-id>/data. Use one private parent mount for
  atomic no-replace rename. Early errors may leave no stage. Unpublished data
  stays in a 0700 stage. Late failures may leave a complete member (0755/0644).
  Check ID and --resource-root DIR --verify before retrying. Old data remains.
  Review older .*.simpleaf-stage-* privately. Some may be readable. On unsupported
  shares copy a verified library from Linux. Only share the root read-only.
  Remounting its parent on Mac can expose private stages to other container UIDs.
  For manual binds verify physical root R and set TAFFISH_SIMPLEAF_RESOURCE_AUTO_MOUNT=0.

Backends and offline configuration
  TAFFISH_CONTAINER_BACKEND=docker taf-simpleaf simpleaf inspect
  Or use podman or apptainer. Apptainer requires Linux with network isolation.
  Export just the selected backend's variable for manual read-only resources.
    Docker    TAFFISH_DOCKER_RUN_ARGS="--volume='$R:/simpleaf-resources:ro'"
    Podman    TAFFISH_PODMAN_RUN_ARGS="--volume='$R:/simpleaf-resources:ro'"
    Apptainer TAFFISH_APPTAINER_RUN_ARGS="--bind='$R:/simpleaf-resources:ro'"
  For local Flex or online setup copy the home to a new directory.
    mkdir simpleaf-home && taf-simpleaf cp -R /opt/simpleaf/home/. simpleaf-home/
  For a writable home export the selected variable with these arguments.
    Docker    TAFFISH_DOCKER_RUN_ARGS="--volume='$PWD/simpleaf-home:/simpleaf-home' --env=ALEVIN_FRY_HOME=/simpleaf-home"
    Podman    TAFFISH_PODMAN_RUN_ARGS="--volume='$PWD/simpleaf-home:/simpleaf-home' --env=ALEVIN_FRY_HOME=/simpleaf-home"
    Apptainer TAFFISH_APPTAINER_RUN_ARGS="--bind='$PWD/simpleaf-home:/simpleaf-home' --env=ALEVIN_FRY_HOME=/simpleaf-home"
  Default offline. Set TAFFISH_SIMPLEAF_ALLOW_NETWORK=1 only for online setup.
  Verify downloads and caches. Helper HTTPS also needs --allow-network.
Help: https://github.com/taffish/simpleaf#readme  https://combine-lab.github.io/simpleaf/

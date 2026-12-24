simpleaf 0.33.0-r1
Usage: taf-simpleaf simpleaf <subcommand> [options]
  taf-simpleaf -- --help                 Upstream help
  Wrapper flags include --help, --version and --compile (show shell without running).
  Keep "simpleaf" before subcommands. Quote spaces twice, as in --output '"index out"'.

Index and quantify local inputs:
  taf-simpleaf simpleaf index --ref-seq transcripts.fa --output index-out --threads 2
  taf-simpleaf simpleaf quant --chemistry 10xv3 --index index-out/index \
    --reads1 R1.fastq.gz --reads2 R2.fastq.gz --output quant-out \
    --threads 2 --t2g-map t2g.tsv --explicit-pl barcodes.txt --resolution cr-like
  Use fresh outputs. Index --overwrite can replace files. Even without it a failed
  retry can leave an old index with new index_info.json. Rebuild pre-0.24 indexes.
  Simpleaf records --keep-duplicates but omits it from piscem. Check indexed IDs.
  Mapping checks only the dictionary it uses. Verify the full index before sharing.
  Quant writes RAD, matrices, labels and logs. --dump-molecules adds Parquet.
  Compare counts by barcode and feature labels. Matrix order can vary.

Chemistry:
  taf-simpleaf simpleaf chemistry detect -1 R1.fastq.gz -2 R2.fastq.gz --whitelist-dir lists --json
  See README for 23 required lists. Without a local directory detection may download them.
  Check verdict and confidence even on exit 0. --blind-discover tries experimental
  inference on no_match. Use regular files for quant --chemistry auto
  --tchem-whitelist-dir lists. Check auto_detect. Auto RNA quant can reject a
  matching tag library. Use a compatible reference and explicit chemistry for features.
  Complex layouts need a writable home for seqproc geometry and segment maps.
  taf-simpleaf simpleaf chemistry lookup --name 10xv3
  Back up the full home. Work in a disposable copy. If the registry is missing,
  lookup, add, remove and clean (with plist/) may download it, even in remove/clean
  previews. Check add --from-json paths and URLs. Imports and --remote-url can fetch lists.
  chemistry add replaces older entries and drops sample_bc_list and probe_sets.
  Even --from-json can create or replace an entry without them and exit 0.
  This can break multiplex-quant if it relies on the registry. Check chemistries.json
  after writing. The lookup command hides both fields. Restore the backup or pass
  a verified sample list and orientation plus the original probe CSV or a matching index.
  refresh --dry-run contacts upstream and can install a missing registry. It writes
  copies to plist_dryrun/. Success deletes the whole directory. Failure may leave it.
  Preview anchored regexes. One fetch name can match many. Even fetch --dry-run
  can create plist/. An empty remove pattern can erase every definition.
  clean --dry-run can list an active sample_bc_list.plist_name. Skip clean if
  needed files appear. Deletion can break multiplex-quant. Restore from backup.

Other tasks:
  taf-simpleaf simpleaf multiplex-quant --help
  Flex --probe-mtx --anndata-out adds probe_quants.h5ad beside quants.h5ad.
  For older indexes use the original --probe-set CSV. Wrong CSVs can mislabel probes.
  --umi-edit-dist 1 with cr-like/cr-like-em is unsupported in USA mode.
  taf-simpleaf simpleaf atac process --help
  Single-end ATAC can exit 0 with an empty BED. Check rows or use true pairs.
  taf-simpleaf simpleaf workflow run --manifest workflow.json
  Offline templates omit the barcode translation table. Old homes may still have it.
  Native workflow refresh or missing template directories can fetch the full archive.
  Antibody, CRISPR and combined 10x feature-barcode templates use wget for the table
  even if cached. Check rights before fetching or sharing. Review local-only manifests.

Local/shared resources:
  Supply your own genome. Use authorized --unfiltered-pl/--explicit-pl,
  --sample-bc-list, --probe-set or --probe-csv files. See README for rights and recipes.
    TAFFISH_SIMPLEAF_RESOURCE_AUTO_MOUNT=0 taf-simpleaf simpleaf-resources \
      --resource-root resources/0.33.0 --recipe recipe.json \
      --source authorized-file.txt --license-file LICENSE.txt \
      --confirm-license --dry-run
  This helper only prints a plan with --dry-run. Remove it to install.
  --system-wide needs a shareable recipe. Reinstall originals in a new 0.33.0 root.
  Keep old roots. Set TAFFISH_SIMPLEAF_RESOURCE_PATH to the new root.
  Use /simpleaf-resources/<member-id>/data. Broken roots fail discovery.
  Automatic search: ~/.local/share, /usr/local/share, /opt/taffish (README).
  Verify manual binds first and set TAFFISH_SIMPLEAF_RESOURCE_AUTO_MOUNT=0.
  Install via one private parent mount with atomic no-replace rename. Early errors
  may leave no stage. Unpublished data stays in a 0700 stage. Late failures can
  leave a complete member (0755, files 0644). Check ID and run --resource-root DIR --verify
  before retrying. Retries preserve old data. Review older .*.simpleaf-stage-* privately
  as some may be readable. For unsupported shares copy a verified library from Linux.

Backends and offline configuration:
  Docker:    TAFFISH_CONTAINER_BACKEND=docker taf-simpleaf simpleaf inspect
  Podman:    TAFFISH_CONTAINER_BACKEND=podman taf-simpleaf simpleaf inspect
  Apptainer: TAFFISH_CONTAINER_BACKEND=apptainer taf-simpleaf simpleaf inspect
  Apptainer needs Linux and site permission for isolated networking.
  Export only the selected variable (R is the verified physical resource root):
    Docker: TAFFISH_DOCKER_RUN_ARGS="--volume='$R:/simpleaf-resources:ro'"
    Podman: TAFFISH_PODMAN_RUN_ARGS="--volume='$R:/simpleaf-resources:ro'"
    Apptainer: TAFFISH_APPTAINER_RUN_ARGS="--bind='$R:/simpleaf-resources:ro'"
  Share only that root read-only. Remounting its parent under the same Mac account
  can expose private stages even to a different container UID.
  Offline by default. Copy the read-only home to a fresh directory. Old caches remain.
    mkdir simpleaf-home
    taf-simpleaf cp -R /opt/simpleaf/home/. simpleaf-home/
  For a writable home export only the selected variable:
    Docker: TAFFISH_DOCKER_RUN_ARGS="--volume='$PWD/simpleaf-home:/simpleaf-home' --env=ALEVIN_FRY_HOME=/simpleaf-home"
    Podman: TAFFISH_PODMAN_RUN_ARGS="--volume='$PWD/simpleaf-home:/simpleaf-home' --env=ALEVIN_FRY_HOME=/simpleaf-home"
    Apptainer: TAFFISH_APPTAINER_RUN_ARGS="--bind='$PWD/simpleaf-home:/simpleaf-home' --env=ALEVIN_FRY_HOME=/simpleaf-home"
  Stay offline for local Flex. Set TAFFISH_SIMPLEAF_ALLOW_NETWORK=1 only for online
  setup. Verify downloads and cached lists. Helper HTTPS also needs --allow-network.
Help: https://github.com/taffish/simpleaf#readme  https://combine-lab.github.io/simpleaf/

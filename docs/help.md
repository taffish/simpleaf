simpleaf 0.32.0-r1

Usage:
  taf-simpleaf -- --help
  taf-simpleaf simpleaf <subcommand> [options]
  Include the explicit "simpleaf" before index/quant/atac/workflow subcommands.

Index and quantify local inputs:
  taf-simpleaf simpleaf index --ref-seq transcripts.fa --output index-out \
    --threads 8 --tmp-dir scratch --ram-limit-gib 8
  taf-simpleaf simpleaf quant --chemistry 10xv3 --index index-out/index \
    --reads1 R1.fastq.gz --reads2 R2.fastq.gz --output quant-out \
    --threads 8 --t2g-map t2g.tsv --unfiltered-pl barcodes.txt --umi-edit-dist 1

Other tasks:
  taf-simpleaf simpleaf multiplex-quant --help
  taf-simpleaf simpleaf atac index --help
  taf-simpleaf simpleaf atac process --help
  taf-simpleaf simpleaf chemistry lookup --name 10xv3
  taf-simpleaf simpleaf workflow run --manifest "workflow.json"
  For command-mode paths with spaces, preserve inner quotes: --output '"index out"'.

Migration:
  Rebuild pre-piscem-0.24 indexes; old indexes are not converted in place.
  Flex probe sets now default to per-probe counting and excluded-probe decoys.
  --gene-level --excluded-probes ignore selects the earlier behavior.
  --compress is lz4 by default; zstd and none are also supported.
  --umi-edit-dist accepts 0/1; 1 with cr-like/cr-like-em is unsupported in USA.

Local/shared resources:
  Supply authorized local permit, sample and probe files explicitly using
  --unfiltered-pl/--explicit-pl, --sample-bc-list, --probe-set or --probe-csv.
  No barcode/probe/genome data is included. Review each resource's own terms.
  Install one fixed member (recipe format and licensing details: README):
    TAFFISH_SIMPLEAF_RESOURCE_AUTO_MOUNT=0 taf-simpleaf simpleaf-resources \
      --resource-root resources/0.32.0 --recipe recipe.json \
      --source authorized-file.txt --license-file LICENSE.txt \
      --confirm-license --dry-run
  Remove --dry-run to install; --system-wide requires a shareable recipe.
  Repeating the command verifies and reuses the same immutable member.
  Set TAFFISH_SIMPLEAF_RESOURCE_PATH to the prepared root; select each file
  with /simpleaf-resources/<member-id>/data in the upstream command.
  Automatic search: ~/.local/share, /usr/local/share, /opt/taffish (README).
  A broken root fails; TAFFISH_SIMPLEAF_RESOURCE_AUTO_MOUNT=0 disables discovery.

Backend use (same CLI and shared-resource interface):
  Docker:    TAFFISH_CONTAINER_BACKEND=docker taf-simpleaf simpleaf inspect
  Podman:    TAFFISH_CONTAINER_BACKEND=podman taf-simpleaf simpleaf inspect
  Apptainer: TAFFISH_CONTAINER_BACKEND=apptainer taf-simpleaf simpleaf inspect
  Apptainer needs Linux and site permission for isolated networking.
  Export only the selected backend's variable (R is the physical host directory):
    Docker: TAFFISH_DOCKER_RUN_ARGS="--volume='$R:/simpleaf-resources:ro'"
    Podman: TAFFISH_PODMAN_RUN_ARGS="--volume='$R:/simpleaf-resources:ro'"
    Apptainer: TAFFISH_APPTAINER_RUN_ARGS="--bind='$R:/simpleaf-resources:ro'"
  Set TAFFISH_SIMPLEAF_RESOURCE_AUTO_MOUNT=0 for manual binds; verify first.

Configuration and network:
  Default networking is disabled. Missing local resources must be supplied;
  the bundled ALEVIN_FRY_HOME is read-only configuration, not a writable cache.
  For Flex caching or online setup, initialize a new, empty host directory:
    mkdir simpleaf-home
    taf-simpleaf cp -R /opt/simpleaf/home/. simpleaf-home/
  Export only the selected backend's variable:
    Docker: TAFFISH_DOCKER_RUN_ARGS="--volume='$PWD/simpleaf-home:/simpleaf-home' --env=ALEVIN_FRY_HOME=/simpleaf-home"
    Podman: TAFFISH_PODMAN_RUN_ARGS="--volume='$PWD/simpleaf-home:/simpleaf-home' --env=ALEVIN_FRY_HOME=/simpleaf-home"
    Apptainer: TAFFISH_APPTAINER_RUN_ARGS="--bind='$PWD/simpleaf-home:/simpleaf-home' --env=ALEVIN_FRY_HOME=/simpleaf-home"
  Keep networking off for local Flex. Only for online setup enable
  TAFFISH_SIMPLEAF_ALLOW_NETWORK=1; upstream dynamic downloads are not the
  fixed-resource helper's validated inventory.
  simpleaf-resources needs both --allow-network and the wrapper opt-in for
  HTTPS setup. Interrupted/failed installation preserves a private diagnostic
  stage; retry uses a new stage and never deletes installed members.
  Shared installation needs Linux storage supporting atomic no-replace
  rename; on unsupported host shares, install on Linux and copy verified data.

Key outputs:
  Index metadata, RAD mappings, count matrices and labels, execution logs.
  --dump-molecules adds alevin/molecules.parquet; --probe-mtx adds probe counts.

Wrapper options:
  taf-simpleaf --help       This usage help.
  taf-simpleaf --version    TAFFISH wrapper version.
  taf-simpleaf --compile    Generated shell without running it.
  taf-simpleaf -- --help    Upstream help.

More help: https://github.com/taffish/simpleaf#readme
Upstream: https://combine-lab.github.io/simpleaf/

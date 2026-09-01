simpleaf 0.30.0-r1

Purpose:
  Build single-cell references, quantify sc/snRNA-seq, process multiplex
  assays and scATAC-seq, and execute simpleaf workflows.

Usage:
  taf-simpleaf -- --help
  taf-simpleaf simpleaf <subcommand> [options]
  Use the explicit "simpleaf" command before index, quant, atac, and other
  subcommands; those subcommand names are not standalone executables.

Main tasks:
  taf-simpleaf simpleaf index --help
  taf-simpleaf simpleaf quant --help
  taf-simpleaf simpleaf multiplex-quant --help
  taf-simpleaf simpleaf atac index --help
  taf-simpleaf simpleaf atac process --help
  taf-simpleaf simpleaf chemistry lookup --name 10xv3
  taf-simpleaf simpleaf workflow run --manifest workflow.json

Direct reference index:
  taf-simpleaf simpleaf index \
    --ref-seq transcripts.fa --output index-out --threads 8 \
    --work-dir local-work --tmp-dir local-sshash-scratch --ram-limit-gib 8

Paired 10x quantification:
  taf-simpleaf simpleaf quant \
    --chemistry 10xv3 --index index-out/index \
    --reads1 sample_R1.fastq.gz --reads2 sample_R2.fastq.gz \
    --output sample-quant --threads 8 --decoder auto \
    --unfiltered-pl barcodes.txt --small-thresh 0

Compatibility warning:
  Piscem 0.23 changed the on-disk index format. Rebuild every index created by
  an earlier piscem release; this app does not convert old indexes in place.

Permit lists, samples, and probes:
  Use one permit-list strategy: --knee, --expect-cells, --forced-cells,
  --explicit-pl, or --unfiltered-pl. Flex --samples SHEET selects registry IDs
  and names while preserving spellings; it needs --chemistry and its registry
  barcode file. Registry data is not bundled/license unstated. Offline, obtain
  authorized local files and use --sample-bc-list/--probe-csv/permit options.

Persistent configuration:
  The bundled ALEVIN_FRY_HOME is ready but immutable/ephemeral. To initialize a
  host directory, first run: mkdir -p "$PWD/simpleaf-home"

  Docker:
    TAFFISH_DOCKER_RUN_ARGS="-e ALEVIN_FRY_HOME=/simpleaf-home -v $PWD/simpleaf-home:/simpleaf-home" \
      taf-simpleaf simpleaf set-paths
  Podman:
    TAFFISH_CONTAINER_BACKEND=podman \
    TAFFISH_PODMAN_RUN_ARGS="-e ALEVIN_FRY_HOME=/simpleaf-home -v $PWD/simpleaf-home:/simpleaf-home" \
      taf-simpleaf simpleaf set-paths
  Apptainer:
    TAFFISH_CONTAINER_BACKEND=apptainer \
    TAFFISH_APPTAINER_RUN_ARGS="--bind $PWD/simpleaf-home:/simpleaf-home --env ALEVIN_FRY_HOME=/simpleaf-home" \
      taf-simpleaf simpleaf set-paths
  A fresh custom home contains program paths only, not the bundled chemistry
  and workflow snapshots. Keep the default home for bundled offline data, or
  explicitly populate/refresh the custom home before those commands; refresh
  needs network. A read-only administrator copy can serve all users, but
  chemistry add/remove/fetch/refresh then cannot write.

Network boundary:
  Explicit local indexing and quantification are offline. Chemistry/workflow
  refresh, chemistry fetch, automatic assay-resource retrieval, and remote
  workflow commands need network. Review resource terms before downloading or
  sharing registry-listed data. No genome or biological database is bundled.

Bundled runtime:
  simpleaf 0.30.0, piscem 0.23.0, alevin-fry 0.18.0, MACS3 3.0.4;
  native linux/amd64 and linux/arm64 images; CPU only; no GUI/service.
  taf-simpleaf piscem --version
  taf-simpleaf alevin-fry --version
  taf-simpleaf macs3 --version

Key outputs:
  index_info.json, simpleaf_index_log.json, index/simpleaf_index.json
  af_map/map.rad, matrices/labels, Flex derived sample/policy files, provenance

Wrapper options:
  taf-simpleaf --help       Show this TAFFISH help.
  taf-simpleaf --version    Show the TAFFISH wrapper version.
  taf-simpleaf --compile    Print the generated wrapper shell.
  taf-simpleaf -- --help    Pass --help to the default simpleaf command.

Documentation: https://combine-lab.github.io/simpleaf/
License: TAFFISH Apache-2.0; bundled upstream components BSD-3-Clause.

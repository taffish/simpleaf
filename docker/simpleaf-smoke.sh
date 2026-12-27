#!/bin/sh
set -eu

SIMPLEAF=/opt/simpleaf/bin/simpleaf
PISCEM=/opt/simpleaf/bin/piscem
ALEVIN_FRY=/opt/simpleaf/bin/alevin-fry
MACS3=/opt/simpleaf/macs3/bin/macs3
EXPECTED_SIMPLEAF=0.34.0
EXPECTED_PISCEM=0.26.0
EXPECTED_ALEVIN_FRY=0.21.0
EXPECTED_MACS3=3.0.4
MODE=${1:-}
TMP_ROOT=${2:-/tmp}

mkdir -p "$TMP_ROOT"
TMP_ROOT=$(mktemp -d "${TMP_ROOT%/}/taf-simpleaf-${MODE}.XXXXXXXX")
finish() {
    status=$?
    if [ "$status" -ne 0 ]; then
        printf 'simpleaf smoke mode=%s exit=%s; diagnostic log tails:\n' "$MODE" "$status" >&2
        find "$TMP_ROOT" -type f -name '*.log' -exec tail -n 30 '{}' \; >&2
    fi
    rm -rf -- "$TMP_ROOT"
    exit "$status"
}
trap finish EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

fail() {
    printf 'simpleaf smoke: %s\n' "$*" >&2
    exit 1
}

new_workdir() {
    work=$(mktemp -d "$TMP_ROOT/work.XXXXXXXX")
    python /opt/simpleaf/share/testdata/simpleaf-smoke.py "$work"
}

run_logged() {
    stage=$1
    log_file=$2
    shift 2
    if "$@" >"$log_file" 2>&1; then
        :
    else
        status=$?
        printf 'smoke-stage=%s exit=%s\n' "$stage" "$status" >&2
        tail -n 200 "$log_file" >&2
        return "$status"
    fi
}

check_help() {
    marker=$1
    shift
    "$@" --help >"$help_file" 2>&1
    grep -F -- "$marker" "$help_file" >/dev/null
}

assert_version() {
    version_expected=$1
    shift
    if version_actual=$("$@" --version 2>&1); then
        :
    else
        version_status=$?
        fail "version command failed ($version_status): $*; output: $version_actual"
    fi
    [ "$version_actual" = "$version_expected" ] || \
        fail "unexpected version for $*: expected '$version_expected', got '$version_actual'"
    printf '%s\n' "$version_actual"
}

version_checks() {
    # Keep the build gate light and share exact expectations with runtime checks.
    assert_version "simpleaf ${EXPECTED_SIMPLEAF}" "$SIMPLEAF"
    assert_version "piscem ${EXPECTED_PISCEM}" "$PISCEM"
    assert_version "alevin-fry ${EXPECTED_ALEVIN_FRY}" "$ALEVIN_FRY"
    assert_version "macs3 ${EXPECTED_MACS3}" "$MACS3"
}

identity_check() {
    version_checks
    RUST_LOG=warn "$SIMPLEAF" inspect >"${TMP_ROOT%/}/simpleaf-inspect-$$.json" 2>&1
    grep -F '"simpleaf_version": "0.34.0"' "${TMP_ROOT%/}/simpleaf-inspect-$$.json" >/dev/null
    grep -F '"version": "0.26.0"' "${TMP_ROOT%/}/simpleaf-inspect-$$.json" >/dev/null
    grep -F '"version": "0.21.0"' "${TMP_ROOT%/}/simpleaf-inspect-$$.json" >/dev/null
    grep -F '"version": "3.0.4"' "${TMP_ROOT%/}/simpleaf-inspect-$$.json" >/dev/null
    grep -Fx 'upstream_commit=766bc6ae26b8a3f101ba6a4f3b660a239f6ed54b' \
        /opt/simpleaf/share/doc/simpleaf/source.txt >/dev/null
    grep -Fx 'linux_amd64_asset_sha256=a56f7a1a1711ae823bd6ae89fe7e37e494395fce51da3926fb2aead379802a51' \
        /opt/simpleaf/share/doc/simpleaf/source.txt >/dev/null
    grep -Fx 'linux_arm64_asset_sha256=b4c4a103f25a5cb9ebffd8e60ae08b607a621ccc07dfa917bd5dffdc24920c70' \
        /opt/simpleaf/share/doc/simpleaf/source.txt >/dev/null
    grep -Fx 'source_archive_sha256=770543a6c4c7443d1ee82a87bdb31510b4224a647a687813de3ec7564969b44b' \
        /opt/simpleaf/share/doc/simpleaf/source.txt >/dev/null
    grep -Fx 'chemistry_registry_sha256=6e43b885f883ae5b3891866e1478cc2b60d6e9a92b4cff60cd4209efebc635e3' \
        /opt/simpleaf/share/doc/simpleaf/source.txt >/dev/null
    grep -Fx 'protocol_estuary_commit=3476e9fceca173cf8f31e1b921bf4d6fb409eb3c' \
        /opt/simpleaf/share/doc/simpleaf/source.txt >/dev/null
    grep -Fx 'upstream_version=0.21.0' \
        /opt/simpleaf/share/doc/alevin-fry/source.txt >/dev/null
    grep -Fx 'upstream_commit=6a393dbe4f9abe0a8fc075e4d0aeb7c08f8abc8e' \
        /opt/simpleaf/share/doc/alevin-fry/source.txt >/dev/null
    grep -Fx 'source_archive_sha256=0b2aea10f10feae7722a990e6e37f99e4aad49d00fb0fd3ab7861f1ac53b894a' \
        /opt/simpleaf/share/doc/alevin-fry/source.txt >/dev/null
    grep -Fx 'runtime_source=official source archive build' \
        /opt/simpleaf/share/doc/alevin-fry/source.txt >/dev/null
    grep -Fx 'cargo_locked=yes' \
        /opt/simpleaf/share/doc/alevin-fry/source.txt >/dev/null
    grep -Fx 'upstream_version=0.26.0' \
        /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
    grep -Fx 'upstream_commit=315c415df1914d4e4bda055df30dc33eaf3589d1' \
        /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
    grep -Fx 'source_archive_sha256=88e8eef0292872902a0947e0a1a3d226291af2f818bbf5d2d54760a0ccf9a2fb' \
        /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
    grep -Fx 'runtime_source=official source archive build' \
        /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
    grep -Fx 'cargo_locked=yes' \
        /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
    grep -Fx 'packed_seq_version=5.1.1' \
        /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
    grep -Fx 'packed_seq_crate_sha256=547c11b1c156bef3cd4f4c604a77b8cc898bc44b246e8dc05bc560cc893f38cf' \
        /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
    grep -Fx 'piscem_index_compatibility=requires_rebuild_of_pre_0.24_indexes' \
        /opt/simpleaf/share/doc/simpleaf/source.txt >/dev/null
    case "$(uname -m)" in
        x86_64)
            grep -Fx 'target_arch=amd64' \
                /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
            grep -Fx 'rustflags=-C target-cpu=x86-64' \
                /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
            grep -Fx 'cpu_mode=scalar' \
                /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
            grep -Fx 'packaging_patch=add locked packed-seq direct dependency with scalar feature for generic x86-64' \
                /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
            ;;
        aarch64)
            grep -Fx 'target_arch=arm64' \
                /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
            grep -Fx 'rustflags=-C target-cpu=generic' \
                /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
            grep -Fx 'cpu_mode=neon' \
                /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
            grep -Fx 'packaging_patch=none' \
                /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
            ;;
        *) fail "unexpected runtime architecture: $(uname -m)" ;;
    esac
    test -s /opt/simpleaf/home/chemistries.json
    test -d /opt/simpleaf/home/protocol-estuary/protocol-estuary-main/protocols
    test -s /opt/simpleaf/share/licenses/simpleaf/LICENSE
    test -s /opt/simpleaf/share/licenses/piscem/LICENSE
    test -s /opt/simpleaf/share/licenses/alevin-fry/LICENSE
    test -s /opt/simpleaf/share/licenses/macs3/LICENSE
    test -s /opt/simpleaf/share/licenses/protocol-estuary/LICENSE
    for binary in "$SIMPLEAF" "$PISCEM" "$ALEVIN_FRY"; do
        ldd "$binary" >"${TMP_ROOT%/}/simpleaf-ldd-$$.txt" 2>&1
        grep -F 'libc.so.6' "${TMP_ROOT%/}/simpleaf-ldd-$$.txt" >/dev/null
        if grep -F 'not found' "${TMP_ROOT%/}/simpleaf-ldd-$$.txt" >/dev/null; then
            cat "${TMP_ROOT%/}/simpleaf-ldd-$$.txt" >&2
            fail "missing dynamic library for $binary"
        fi
    done
    python -c 'import importlib.metadata as md; import MACS3, numpy, scipy, sklearn, hmmlearn, cykhash; assert md.version("MACS3") == "3.0.4"'
    find /opt/simpleaf/macs3 -type f -name '*.so' -print0 | \
        xargs -0 -r ldd >"${TMP_ROOT%/}/simpleaf-python-ldd-$$.txt"
    if grep -F 'not found' "${TMP_ROOT%/}/simpleaf-python-ldd-$$.txt" >/dev/null; then
        cat "${TMP_ROOT%/}/simpleaf-python-ldd-$$.txt" >&2
        fail "missing Python extension library"
    fi
    rm -f "${TMP_ROOT%/}/simpleaf-inspect-$$.json" \
        "${TMP_ROOT%/}/simpleaf-ldd-$$.txt" \
        "${TMP_ROOT%/}/simpleaf-python-ldd-$$.txt"
}

interfaces_check() {
    help_file="${TMP_ROOT%/}/taf-simpleaf-help-$$.txt"
    check_help 'multiplex-quant' "$SIMPLEAF"
    check_help '--probe-csv' "$SIMPLEAF" index
    check_help '--tmp-dir' "$SIMPLEAF" index
    check_help '--ram-limit-gib' "$SIMPLEAF" index
    check_help '--call-cells-method' "$SIMPLEAF" quant
    check_help '--call-cells-force' "$SIMPLEAF" multiplex-quant
    check_help '--method' "$ALEVIN_FRY" call-cells
    check_help '--write-filtered-mtx' "$ALEVIN_FRY" call-cells
    check_help '--anndata-out' "$SIMPLEAF" quant
    check_help '--decoder' "$SIMPLEAF" quant
    check_help '--thread-policy' "$SIMPLEAF" quant
    check_help '--with-position' "$SIMPLEAF" quant
    check_help '--small-thresh' "$SIMPLEAF" quant
    check_help '--umi-edit-dist' "$SIMPLEAF" quant
    check_help '--compress' "$SIMPLEAF" quant
    check_help '--dump-molecules' "$SIMPLEAF" quant
    check_help '--cell-bc-correction' "$SIMPLEAF" quant
    check_help '--cell-bc-neighborhood' "$SIMPLEAF" quant
    check_help '--cell-bc-confidence' "$SIMPLEAF" quant
    check_help '--collate-memory-limit' "$SIMPLEAF" quant
    check_help '--sample-bc-list' "$SIMPLEAF" multiplex-quant
    check_help '--samples' "$SIMPLEAF" multiplex-quant
    check_help '--umi-edit-dist' "$SIMPLEAF" multiplex-quant
    check_help '--gene-level' "$SIMPLEAF" multiplex-quant
    check_help '--probe-mtx' "$SIMPLEAF" multiplex-quant
    check_help '--sample-bc-ori' "$SIMPLEAF" multiplex-quant
    check_help '--small-thresh' "$SIMPLEAF" multiplex-quant
    check_help '--sample-bc-correction' "$SIMPLEAF" multiplex-quant
    check_help '--sample-bc-neighborhood' "$SIMPLEAF" multiplex-quant
    check_help '--sample-bc-confidence' "$SIMPLEAF" multiplex-quant
    check_help '--gpl-memory-limit' "$SIMPLEAF" multiplex-quant
    check_help '--gpl-tmp-dir' "$SIMPLEAF" multiplex-quant
    check_help '--collate-memory-limit' "$SIMPLEAF" multiplex-quant
    check_help '--blind-discover' "$SIMPLEAF" chemistry detect
    check_help '--whitelist-dir' "$SIMPLEAF" chemistry detect
    check_help '--auto-allow-medium' "$SIMPLEAF" quant
    check_help '--tchem-whitelist-dir' "$SIMPLEAF" quant
    check_help '--seqproc-geom' "$PISCEM" map-sc
    check_help '--seqproc-bind' "$PISCEM" map-sc
    check_help 'lookup' "$SIMPLEAF" chemistry
    check_help 'process' "$SIMPLEAF" atac
    check_help '--work-dir' "$SIMPLEAF" atac index
    check_help '--ram-limit-gib' "$SIMPLEAF" atac index
    check_help '--call-peaks' "$SIMPLEAF" atac process
    check_help '--decoder' "$SIMPLEAF" atac process
    check_help '--thread-policy' "$SIMPLEAF" atac process
    check_help '--barcode-length' "$SIMPLEAF" atac process
    check_help '--cell-bc-correction' "$SIMPLEAF" atac process
    check_help '--cell-bc-neighborhood' "$SIMPLEAF" atac process
    check_help '--cell-bc-confidence' "$SIMPLEAF" atac process
    check_help 'patch' "$SIMPLEAF" workflow
    check_help '--manifest' "$SIMPLEAF" workflow run
    check_help 'map-sc' "$PISCEM"
    check_help 'generate-permit-list' "$ALEVIN_FRY"
    check_help 'callpeak' "$MACS3"
    rm -f "$help_file"
}

registry_check() {
    new_workdir
    RUST_LOG=warn "$SIMPLEAF" chemistry lookup --name 10xv3 >"$work/chemistry.json"
    grep -F '1{b[16]u[12]x:}2{r:}' "$work/chemistry.json" >/dev/null
    RUST_LOG=warn "$SIMPLEAF" chemistry lookup \
        --name 10x-flexv2-gex-3p-config-b >"$work/flexv2-chemistry.json"
    grep -F 'CCCATATAAGAAAACCTGAATACGCGGTT' "$work/flexv2-chemistry.json" >/dev/null
    grep -F '737K-flex-v2.txt' "$work/flexv2-chemistry.json" >/dev/null
    grep -F '"sample_bc_ori": "forward"' /opt/simpleaf/home/chemistries.json >/dev/null
    RUST_LOG=warn "$SIMPLEAF" workflow list >"$work/workflows.txt"
    grep -F 'simpleaf-index' "$work/workflows.txt" >/dev/null
    RUST_LOG=warn "$SIMPLEAF" workflow get \
        --name simpleaf-index --output "$work/export" >"$work/get.log" 2>&1
    test -s "$work/export/simpleaf-index_template/simpleaf-index.jsonnet"
    custom_home="$work/custom-home"
    ALEVIN_FRY_HOME="$custom_home" RUST_LOG=warn "$SIMPLEAF" set-paths
    test -s "$custom_home/simpleaf_info.json"
    ALEVIN_FRY_HOME="$custom_home" RUST_LOG=warn "$SIMPLEAF" inspect >"$work/custom-inspect.json" 2>&1
    grep -F '"version": "3.0.4"' "$work/custom-inspect.json" >/dev/null
    rm -rf "$work"
}

index_check() {
    new_workdir
    mkdir -p "$work/rna-tmp" "$work/atac-tmp"
    run_logged index-rna "$work/index.log" "$SIMPLEAF" index \
        --ref-seq "$work/ref.fa" \
        --output "$work/rna-index" \
        --work-dir "$work/rna-work" \
        --threads 1 \
        --kmer-length 21 \
        --minimizer-length 15 \
        --tmp-dir "$work/rna-tmp" \
        --ram-limit-gib 1 \
        --dict tiny
    test -s "$work/rna-index/index/piscem_idx.ctab"
    test -s "$work/rna-index/index/piscem_idx.refinfo"
    test -s "$work/rna-index/index/piscem_idx.ssi"
    test -s "$work/rna-index/index/piscem_idx.ssi.mphf"
    grep -F '"index_type": "piscem"' "$work/rna-index/index/simpleaf_index.json" >/dev/null
    run_logged index-atac "$work/atac-index.log" "$SIMPLEAF" atac index \
        --input "$work/ref.fa" \
        --output "$work/atac-index" \
        --work-dir "$work/atac-work" \
        --threads 1 \
        --kmer-length 21 \
        --minimizer-length 15 \
        --tmp-dir "$work/atac-tmp" \
        --ram-limit-gib 1
    test -s "$work/atac-index/index/piscem_idx.ctab"
    test -s "$work/atac-index/index/simpleaf_index.json"
    grep -F 'piscem build' "$work/atac-index/index/simpleaf_index.json" >/dev/null
    rm -rf "$work"
}

quant_check() {
    new_workdir
    run_logged quant-index "$work/index.log" "$SIMPLEAF" index \
        --ref-seq "$work/ref.fa" \
        --output "$work/index" \
        --work-dir "$work/index-work" \
        --threads 1 \
        --kmer-length 21 \
        --minimizer-length 15 \
        --dict tiny
    run_logged quant-run "$work/quant.log" "$SIMPLEAF" quant \
        --chemistry '1{b[16]u[12]x:}2{r:}' \
        --output "$work/quant" \
        --threads 1 \
        --index "$work/index/index" \
        --reads1 "$work/reads1.fastq" \
        --reads2 "$work/reads2.fastq" \
        --explicit-pl "$work/permit.txt" \
        --t2g-map "$work/t2g.tsv" \
        --decoder serial \
        --thread-policy "$work/thread-policy.json" \
        --with-position \
        --cell-bc-correction frequency \
        --cell-bc-neighborhood hamming-1 \
        --cell-bc-confidence 39/40 \
        --collate-memory-limit 256MiB \
        --small-thresh 0 \
        --umi-edit-dist 1 \
        --compress zstd \
        --dump-molecules \
        --resolution cr-like \
        --dict tiny
    test -s "$work/quant/af_map/map.rad"
    test -s "$work/quant/af_quant/alevin/quants_mat.mtx"
    test -s "$work/quant/af_quant/alevin/molecules.parquet"
    test -s "$work/quant/af_quant/alevin/quants_mat_rows.txt"
    test -s "$work/quant/af_quant/alevin/quants_mat_cols.txt"
    test -s "$work/quant/af_quant/correction_plan.bin"
    test -s "$work/quant/simpleaf_quant_log.json"
    grep -Fx 'AAAAAAAAAAAAAAAA' "$work/quant/af_quant/alevin/quants_mat_rows.txt" >/dev/null
    grep -Fx 'geneA' "$work/quant/af_quant/alevin/quants_mat_cols.txt" >/dev/null
    grep -Fx 'geneB' "$work/quant/af_quant/alevin/quants_mat_cols.txt" >/dev/null
    grep -F 'piscem map-sc' "$work/quant/simpleaf_quant_log.json" >/dev/null
    grep -F 'alevin-fry quant' "$work/quant/simpleaf_quant_log.json" >/dev/null
    grep -F -- '--decoder serial' "$work/quant/simpleaf_quant_log.json" >/dev/null
    grep -F -- '--with-position' "$work/quant/simpleaf_quant_log.json" >/dev/null
    grep -F -- '--small-thresh 0' "$work/quant/simpleaf_quant_log.json" >/dev/null
    grep -F -- '--cell-bc-correction frequency' "$work/quant/simpleaf_quant_log.json" >/dev/null
    grep -F -- '--cell-bc-neighborhood hamming-1' "$work/quant/simpleaf_quant_log.json" >/dev/null
    grep -F -- '--cell-bc-confidence 39/40' "$work/quant/simpleaf_quant_log.json" >/dev/null
    grep -F -- '--memory-limit 256MiB' "$work/quant/simpleaf_quant_log.json" >/dev/null
    grep -F -- '--umi-edit-dist 1' "$work/quant/simpleaf_quant_log.json" >/dev/null
    grep -F -- 'zstd' "$work/quant/simpleaf_quant_log.json" >/dev/null
    grep -F -- '-t 2' "$work/quant/simpleaf_quant_log.json" >/dev/null
    rm -rf "$work"
}

workflow_check() {
    new_workdir
    run_logged workflow-run "$work/workflow.log" "$SIMPLEAF" workflow run \
        --manifest "$work/workflow.json"
    test -f "$work/workflow-out/executed.txt"
    test -s "$work/workflow-out/simpleaf_workflow_log.json"
    test -s "$work/workflow-out/workflow_execution_log.json"
    grep -F '"Succeed": true' "$work/workflow-out/simpleaf_workflow_log.json" >/dev/null
    rm -rf "$work"
}

flex_check() {
    new_workdir
    cp -a /opt/simpleaf/home "$work/flex-home"
    export ALEVIN_FRY_HOME="$work/flex-home"
    run_logged multiplex "$work/flex.log" "$SIMPLEAF" multiplex-quant \
        --geometry '1{b[16]u[12]s[4]x:}2{r:}' \
        --cell-bc-list "$work/permit.txt" --sample-bc-list "$work/samples.tsv" \
        --sample-bc-ori forward --probe-set "$work/probes.csv" \
        --reads1 "$work/flex1.fastq" --reads2 "$work/reads2.fastq" \
        --output "$work/flex" --threads 2 --kmer-length 21 --min-reads 1 \
        --umi-edit-dist 1 --probe-mtx --dump-molecules --anndata-out
    test -s "$work/flex/af_quant/alevin/quants_mat.mtx"
    test -s "$work/flex/af_quant/alevin/quants.h5ad"
    test -s "$work/flex/af_quant/alevin/probe_quants.h5ad"
    python -c 'import pathlib, sys; a,b=map(pathlib.Path,sys.argv[1:]); assert a.read_bytes()==b.read_bytes()' "$work/probes.csv" "$work/flex/af_quant/probe_set.csv"
    test -s "$work/flex/af_quant/alevin/molecules.parquet"
    grep -F 'quant-probe' "$work/flex.log" >/dev/null
    grep -F 'geneA' "$work/flex/af_quant/alevin/quants_mat_cols.txt" >/dev/null
    rm -rf "$work"
}

atac_check() {
    new_workdir
    run_logged atac-index "$work/atac-index.log" "$SIMPLEAF" atac index \
        --input "$work/ref.fa" --output "$work/atac-index" --threads 2 \
        --kmer-length 21 --minimizer-length 15 --ram-limit-gib 1 --work-dir "$work/atac-work"
    run_logged atac-process "$work/atac.log" "$SIMPLEAF" atac process \
        --chemistry 10x-v1 --index "$work/atac-index/index" \
        --reads1 "$work/atac1.fastq" --reads2 "$work/atac2.fastq" --barcode-reads "$work/barcodes.fastq" \
        --unfiltered-pl "$work/permit.txt" --permit-barcode-ori fw --min-reads 1 \
        --threads 2 --output "$work/atac" --decoder serial
    test -s "$work/atac/af_process/map.bed"
    test -s "$work/atac/simpleaf_process_log.json"
    rm -rf "$work"
}

macs_check() {
    new_workdir
    run_logged macs-callpeak "$work/macs.log" "$MACS3" callpeak \
        -t "$work/reads.bed" \
        -f BED \
        -g 1000 \
        -n smoke \
        --outdir "$work/macs" \
        --nomodel \
        --extsize 50 \
        --shift 0 \
        --keep-dup all \
        -B \
        --nolambda \
        -p 0.99
    test -s "$work/macs/smoke_peaks.xls"
    test -s "$work/macs/smoke_treat_pileup.bdg"
    grep -F 'chr1' "$work/macs/smoke_treat_pileup.bdg" >/dev/null
    rm -rf "$work"
}

case "$MODE" in
    buildtime)
        # No data-dependent analysis, rendering or network access in the build gate.
        version_checks
        python -c 'import MACS3, numpy, scipy, sklearn, hmmlearn, cykhash'
        ;;
    identity)
        identity_check
        ;;
    interfaces)
        interfaces_check
        ;;
    registry)
        registry_check
        ;;
    index)
        index_check
        ;;
    quant)
        quant_check
        ;;
    workflow)
        workflow_check
        ;;
    macs)
        macs_check
        ;;
    resources)
        python3 /opt/simpleaf/share/testdata/test-resources.py --work-root "$TMP_ROOT"
        ;;
    flex) flex_check ;;
    atac) atac_check ;;
    *)
        fail 'usage: simpleaf-smoke.sh {buildtime|identity|interfaces|registry|index|quant|workflow|macs|resources|flex|atac} [tmp-root]'
        ;;
esac

printf 'simpleaf smoke %s: PASS\n' "$MODE"

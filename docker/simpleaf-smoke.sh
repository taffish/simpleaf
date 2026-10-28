#!/bin/sh
set -eu

SIMPLEAF=/opt/simpleaf/bin/simpleaf
PISCEM=/opt/simpleaf/bin/piscem
ALEVIN_FRY=/opt/simpleaf/bin/alevin-fry
MACS3=/opt/simpleaf/macs3/bin/macs3
EXPECTED_SIMPLEAF=0.32.0
EXPECTED_PISCEM=0.24.0
EXPECTED_ALEVIN_FRY=0.19.0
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
    grep -F '"simpleaf_version": "0.32.0"' "${TMP_ROOT%/}/simpleaf-inspect-$$.json" >/dev/null
    grep -F '"version": "0.24.0"' "${TMP_ROOT%/}/simpleaf-inspect-$$.json" >/dev/null
    grep -F '"version": "0.19.0"' "${TMP_ROOT%/}/simpleaf-inspect-$$.json" >/dev/null
    grep -F '"version": "3.0.4"' "${TMP_ROOT%/}/simpleaf-inspect-$$.json" >/dev/null
    grep -Fx 'upstream_commit=b5b151b4d87aeaad1506245beee3269d88f2c7f5' \
        /opt/simpleaf/share/doc/simpleaf/source.txt >/dev/null
    grep -Fx 'linux_amd64_asset_sha256=1cd6868b402b28c452b0a3a4a1ba4672cd5ad1800713a4895ebbaa68530c0d31' \
        /opt/simpleaf/share/doc/simpleaf/source.txt >/dev/null
    grep -Fx 'linux_arm64_asset_sha256=7c8396d6859a88c0cf471cc927a342199b4be933c1042e95536234059019c30f' \
        /opt/simpleaf/share/doc/simpleaf/source.txt >/dev/null
    grep -Fx 'source_archive_sha256=5ce35b117db0e4eca0d913d576626dbb3147601209fe6de48340a42871b9fe1b' \
        /opt/simpleaf/share/doc/simpleaf/source.txt >/dev/null
    grep -Fx 'chemistry_registry_sha256=85d4ec8918f971787a28f59e05a037930f0090086bd7f406cbc3fc8d145ccc35' \
        /opt/simpleaf/share/doc/simpleaf/source.txt >/dev/null
    grep -Fx 'protocol_estuary_commit=3476e9fceca173cf8f31e1b921bf4d6fb409eb3c' \
        /opt/simpleaf/share/doc/simpleaf/source.txt >/dev/null
    grep -Fx 'upstream_version=0.19.0' \
        /opt/simpleaf/share/doc/alevin-fry/source.txt >/dev/null
    grep -Fx 'upstream_commit=1117219ec9cbd070293df0a329a37d9fc44be44a' \
        /opt/simpleaf/share/doc/alevin-fry/source.txt >/dev/null
    grep -Fx 'source_archive_sha256=9e221b79b37b161fe425d63b432c01a1d85409ca1a699944fddf45c810baa1de' \
        /opt/simpleaf/share/doc/alevin-fry/source.txt >/dev/null
    grep -Fx 'runtime_source=official source archive build' \
        /opt/simpleaf/share/doc/alevin-fry/source.txt >/dev/null
    grep -Fx 'cargo_locked=yes' \
        /opt/simpleaf/share/doc/alevin-fry/source.txt >/dev/null
    grep -Fx 'upstream_version=0.24.0' \
        /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
    grep -Fx 'upstream_commit=b19ee697da41647d3636211dfd1c5b150661abcd' \
        /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
    grep -Fx 'source_archive_sha256=f2c500a573d7edb14be25662fee28cf0092e25455e7e89140821f453a205d9fe' \
        /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
    grep -Fx 'runtime_source=official source archive build' \
        /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
    grep -Fx 'cargo_locked=yes' \
        /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
    grep -Fx 'packed_seq_version=5.0.0' \
        /opt/simpleaf/share/doc/piscem/source.txt >/dev/null
    grep -Fx 'packed_seq_crate_sha256=5a3a89b413dff56614047583dad3cc5c4a61ad16a436a578dfaf8c214e98734a' \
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

"""Audit a MySQL schema against the main CSV and optionally compare two schemas."""

import argparse
import csv
import json
import math
import re
import subprocess
import sys
from pathlib import Path


TABLES = (
    "disease_genotype_links", "disease_information", "diseases", "homology_genes",
    "homology_relationships", "impc_parameter_description", "impc_procedure",
    "lacz_tissues", "mouse_alleles", "mouse_gene_ensembl_candidates", "mouse_genes",
    "parameter_group_members", "parameter_groups", "phenotype_analysis",
    "phenotype_lacz", "phenotype_parameters", "stg_phenotype_analysis",
)
ANALYSIS_FIELDS = (
    "analysis_id", "gene_accession_id", "gene_symbol", "allele_symbol", "strain_name",
    "parameter_id", "pvalue", "parameter_name", "mouse_life_stage", "source_file",
)
TISSUES = (
    "blood", "brain", "colon", "eye", "heart", "kidney", "liver", "lung",
    "skeletal_muscle", "skin", "vascular_system",
)
NULLABLE = {"allele_symbol", "parameter_id", "pvalue", "mouse_life_stage"}


def normalized(value):
    value = value.strip()
    return None if value in ("", "NA") else value


def load_csv(path):
    with path.open(encoding="utf-8-sig", newline="") as stream:
        reader = csv.DictReader(stream)
        required = set(ANALYSIS_FIELDS) | {f"lacz_{code}" for code in TISSUES}
        if not required <= set(reader.fieldnames or ()):
            raise ValueError("Wrong main CSV headers")
        records = {}
        for row in reader:
            key = row["analysis_id"].strip()
            if not key or key in records:
                raise ValueError(f"Missing or duplicate analysis_id: {key}")
            records[key] = row
    if len(records) != 27971:
        raise ValueError(f"Expected 27971 distinct source analyses, found {len(records)}")
    return records


def audit(args):
    schemas = (args.restore,) if args.csv_only else (args.rebuild, args.restore)
    for name in schemas:
        if not re.fullmatch(r"[A-Za-z0-9_]{1,64}", name):
            raise ValueError(f"Unsupported schema name: {name}")
    if not args.csv_only and args.rebuild == args.restore:
        raise ValueError("Choose two distinct schemas")

    source = load_csv(args.csv)
    command = [
        str(args.mysql), "--no-defaults", "--batch", "--raw", "--skip-column-names",
        "--default-character-set=utf8mb4", f"--user={args.user}",
        "--skip-password" if args.skip_password else "--password",
    ]
    if args.pipe:
        command += ["--protocol=PIPE", f"--socket={args.pipe}"]
    else:
        command += [f"--host={args.host}", f"--port={args.port}"]

    checksum_sql = ""
    if not args.csv_only:
        qualified_tables = [f"{schema}.{table}" for schema in schemas for table in TABLES]
        checksum_sql = f"CHECKSUM TABLE {', '.join(qualified_tables)} EXTENDED;"
    fields = ", ".join(ANALYSIS_FIELDS)
    query = f"""
    {checksum_sql}
    SELECT JSON_ARRAY('analysis', {fields}) FROM {args.restore}.phenotype_analysis;
    SELECT JSON_ARRAY('lacz', analysis_id, tissue_code, lacz_status)
    FROM {args.restore}.phenotype_lacz;
    """
    result = subprocess.run(
        [*command, "--execute", query], check=True, stdout=subprocess.PIPE, encoding="utf-8",
    )

    checksums = {}
    seen_analyses = set()
    seen_cells = set()
    mismatched_analyses = 0
    mismatched_cells = 0
    extra_analyses = 0
    extra_cells = 0
    for line in result.stdout.split("\n"):
        if not line:
            continue
        if not line.startswith("["):
            table, checksum = line.split("\t")
            checksums[table] = checksum
            continue
        section, key, *values = json.loads(line)
        source_row = source.get(key)
        if section == "analysis":
            if source_row is None or key in seen_analyses:
                extra_analyses += 1
                continue
            seen_analyses.add(key)
            mismatch = False
            for field, value in zip(ANALYSIS_FIELDS[1:], values, strict=True):
                source_value = source_row[field]
                expected = normalized(source_value) if field in NULLABLE else source_value.strip()
                if field == "pvalue" and expected is not None:
                    equal = value is not None and math.isclose(float(expected), value, rel_tol=1e-14)
                else:
                    equal = expected == value
                mismatch = mismatch or not equal
            mismatched_analyses += mismatch
        else:
            tissue, status = values
            cell = (key, tissue)
            if source_row is None or tissue not in TISSUES or cell in seen_cells:
                extra_cells += 1
                continue
            seen_cells.add(cell)
            mismatched_cells += status != normalized(source_row[f"lacz_{tissue}"])

    checksum_failures = []
    if not args.csv_only:
        for table in TABLES:
            rebuilt = checksums.get(f"{args.rebuild}.{table}")
            restored = checksums.get(f"{args.restore}.{table}")
            if rebuilt in (None, "NULL") or rebuilt != restored:
                checksum_failures.append(table)
        print(f"Table checksums matched: {len(TABLES) - len(checksum_failures)}/{len(TABLES)}")
        if checksum_failures:
            print("Checksum differences:", ", ".join(checksum_failures))
    missing_analyses = len(source) - len(seen_analyses)
    missing_cells = len(source) * len(TISSUES) - len(seen_cells)
    print(f"CSV analyses checked: {len(seen_analyses)}; missing: {missing_analyses}; "
          f"extra: {extra_analyses}; values differ: {mismatched_analyses}")
    print(f"CSV LacZ cells checked: {len(seen_cells)}; missing: {missing_cells}; "
          f"extra: {extra_cells}; values differ: {mismatched_cells}")
    return int(bool(checksum_failures or any((
        missing_analyses, extra_analyses, mismatched_analyses,
        missing_cells, extra_cells, mismatched_cells,
    ))))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--csv", required=True, type=Path)
    parser.add_argument(
        "--csv-only", action="store_true",
        help="Compare the schema in --restore directly with the CSV without a reference schema.",
    )
    parser.add_argument("--mysql", type=Path, default=Path("mysql"))
    parser.add_argument("--rebuild", default="impc_mouse_phenotype_group9_release")
    parser.add_argument("--restore", default="impc_mouse_phenotype_group9_verify")
    parser.add_argument("--user", default="root")
    parser.add_argument("--host", default="localhost")
    parser.add_argument("--port", type=int, default=3306)
    parser.add_argument("--pipe", help="Use a Windows named pipe for an isolated local test.")
    parser.add_argument("--skip-password", action="store_true", help="For an isolated test only.")
    try:
        return audit(parser.parse_args())
    except subprocess.CalledProcessError as error:
        print(f"Verification failed: MySQL exited with status {error.returncode}. See the error above.",
              file=sys.stderr)
        return 2
    except (ValueError, OSError) as error:
        print(f"Verification failed: {error}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())

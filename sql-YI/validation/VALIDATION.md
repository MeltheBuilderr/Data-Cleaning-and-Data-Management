# Group 9 database release validation

## Backup files

The backup archive contains a MySQL dump with schema and data. Restore the extracted SQL to a new, empty database using the steps in [README.md](../README.md).

| File | Bytes | SHA-256 |
| --- | ---: | --- |
| [group9_database.rar](../group9_database.rar) | 3,439,536 | `e1136510f8a835b2c150ac5945b84a240683c1bdf29f5b97c5b38bf714bceab0` |
| `group9_database.sql` (extracted) | 40,142,690 | `65840e4c3b09d582043a504bfe9f4fbe9f8fdfb87680defaecbad0f4baef8fc2` |

## Restore and check results

The archive was extracted and restored on 1 December 2026 using a native MySQL 9.7.2 client and an isolated server. The checks ran on the database restored from this archive. The three scripts use the active database selected in the SQL editor.

| Check | Result |
| --- | ---: |
| Base tables / primary keys / foreign keys | 17 / 17 / 17 |
| Named indexes | 18 |
| Table row counts passing the Group 9 baseline | 17 / 17 |
| Phenotype analyses | 27,971 |
| Disease information rows | 13,912 |
| LacZ analysis–tissue rows | 307,681 |
| Missing / extra / changed analysis rows against staging | 0 / 0 / 0 |
| Missing / extra / changed LacZ values against staging | 0 / 0 / 0 |
| SQL NULL LacZ statuses | 3,071 |
| Parameter groups / memberships | 6 / 479 |
| Pending MGI–Ensembl candidates | 6,742 |

[01_validate_data.sql](../01_validate_data.sql) reports 193 analyses with a missing parameter ID and 5,846 with a parameter ID absent from the supplied description catalogue. These analyses remain in the restored database. [03_review_parameter_groups.sql](../03_review_parameter_groups.sql) returned 479 memberships. The Images group contains 29 catalogue parameters with zero linked analyses in the supplied data.

## Independent source comparison

The restored phenotype and LacZ tables were also compared with the repository's cleaned `final_data/final_main_data.csv` using Python's CSV reader. Analysis records were matched by `analysis_id`, and LacZ values by `(analysis_id, tissue_code)`. Empty or `NA` values were treated as SQL NULL. Nonmissing p-values were compared with a relative tolerance of `1e-14`.

| Compared with the cleaned CSV | Checked | Missing | Extra | Changed |
| --- | ---: | ---: | ---: | ---: |
| Phenotype analyses | 27,971 | 0 | 0 | 0 |
| LacZ values | 307,681 | 0 | 0 | 0 |

The restored analysis table retained 201 numeric p-values equal to zero.

### Group 9 local PowerShell verification

Group 9 ran [verify_release.py](verify_release.py) in single-database mode against the existing `impc_mouse_phenotype_restore3` database and the local cleaned CSV `files_clean_FINAL_cleaned.csv`. The command used `--restore impc_mouse_phenotype_restore3 --csv-only` and returned:

```text
CSV analyses checked: 27971; missing: 0; extra: 0; values differ: 0
CSV LacZ cells checked: 307681; missing: 0; extra: 0; values differ: 0
```

To repeat the CSV comparison with one database, run this command in PowerShell from the repository root. Use the name of your restored database and adjust the MySQL client path or user if needed. The script prompts for your MySQL password.

```powershell
python .\sql-YI\validation\verify_release.py --csv .\final_data\final_main_data.csv --restore impc_mouse_phenotype_restore3 --csv-only
```

For a two-database table checksum comparison, run the same script with both `--rebuild` and `--restore`, omitting `--csv-only`. The CSV comparison uses the database named by `--restore` in either mode.

## Demonstration genotype queries

[02_query_genes.sql](../02_query_genes.sql) matched 532 analyses across the five configured examples. It returned five provisional homology relationships across Apeh, Lrrc51, and Trp53bp2. Direct disease queries reported `Genotype ID not supplied` for all five examples. The query uses nominal p < 0.05. The coursework report should use the four confirmed configurations and their corresponding Shiny plots.

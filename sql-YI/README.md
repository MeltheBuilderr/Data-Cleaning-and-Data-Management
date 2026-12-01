# 7BBG1003 Group 9 — IMPC MySQL database

The database combines mouse phenotype analysis records with IMPC parameter and procedure metadata, Disease Ontology associations, and the Group 9 bespoke homology dataset. The SQL scripts use the MySQL database `impc_mouse_phenotype_restore2`.

## SQL files

| Script | Purpose |
| --- | --- |
| `01_create_tables.sql` | Creates 13 tables with primary keys, foreign keys and data constraints. |
| `02_create_indexes.sql` | Creates 17 named indexes for phenotype, disease, parameter and homology queries. |
| `03_import_data.sql` | Loads six supporting CSVs, documents the manual phenotype import, and populates parameter groups and candidate mappings. |
| `04_validate_data.sql` | Compares the database with the Group 9 baseline and checks data integrity. |
| `05_query_genes.sql` | Retrieves phenotype, disease and bespoke homology results for the five Group 9 targets. |

## Method 1 — Restore the SQL dump

Use this method to review a completed database.

1. Create an empty MySQL database called `impc_mouse_phenotype_restore2`.
2. In DBeaver, select the target database and restore the supplied SQL dump. For a plain SQL dump compatible with DBeaver's SQL editor, open the file on the target connection and run it as a script. Confirm that the restored database contains the tables and their data.
3. Run `04_validate_data.sql` to review the restored database, then run `05_query_genes.sql` to review the collaborator queries. Run `05` from the top in one MySQL session so its temporary target table is available to the relevant sections.

The dump already contains the imported tables, indexes and rows, including the main phenotype data. Use Method 2 when you need to rebuild from CSVs.

## Method 2 — Rebuild from CSVs and export a dump

1. Create an empty `impc_mouse_phenotype_restore2` database. Run `01_create_tables.sql`, then `02_create_indexes.sql`.
2. Open `03_import_data.sql`. Replace each `your path/` prefix in the six `LOAD DATA LOCAL INFILE` statements with the local directory containing the CSV files. Keep each filename and the surrounding single quotes. Enable local file loading on the MySQL server and client connection, then run **Step 1**.
3. Complete **Step 2** in DBeaver. Compare the main CSV's gene and parameter IDs with the parent tables and add any missing IDs as described in the script. Select the existing `phenotype_analysis` table and use **Import Data** to load `files_clean_FINAL_cleaned.csv`. Use UTF-8, commas, double-quote quoting and the first row as headers. Map columns by name, interpret empty values and `NA` as SQL `NULL`, and keep foreign-key checks enabled. Confirm **27,971 rows** and commit the import.
4. Run **Step 3** of `03_import_data.sql` to populate the remaining parameter group memberships and recompute candidate MGI-to-Ensembl mappings. Run `04_validate_data.sql` and `05_query_genes.sql` before exporting.
5. Use your database client's export or backup interface to save the verified database as a **schema-and-data SQL dump**. Include the table definitions, indexes, constraints and table rows. Use the resulting SQL file with Method 1 to reproduce the database for review.

## Reading `04_validate_data.sql`

| Section | What it checks | Group 9 baseline or expected result |
| --- | --- | --- |
| **1. Tables, keys and indexes** | Reports the current database, table count, primary and foreign keys, and named indexes. The detail queries list the columns used by keys and indexes. | `impc_mouse_phenotype_restore2`, **13 base tables** and **17 named indexes**. |
| **2. Table row counts** | Compares expected and actual row counts for all 13 tables. | Each table should report `OK`. The phenotype table has **27,971** rows, the disease information table **13,912**, and the homology relationships table **50,663**. |
| **3. Integrity checks** | Checks foreign-key coverage, p-values in `[0, 1]`, homology identity percentages in `[0, 100]`, and species consistency between relationships and gene records. | Each `issue_count` should be **0**. |
| **4. Phenotype missing values and types** | Counts missing parameter IDs and p-values, checks for residual blank or literal `NA` values, and reports the column definitions. | **193** missing parameter IDs and **341** missing p-values. |
| **5. Candidate mappings** | Counts MGI-to-Ensembl candidates by review status and lists MGI IDs with more than one stored candidate. | **6,742 pending candidates** across **6,742 distinct MGI IDs**. The multiple-candidate query is expected to return zero rows for this baseline. |
| **6. Parameter groups** | Compares the number of parameter members and associated phenotype analysis records for each group. | Each group should report `OK` against the counts below. |

| Parameter group | Parameter members | Linked analysis records |
| --- | ---: | ---: |
| Weight | 12 | 82 |
| Images | 29 | 0 |
| Brain | 87 | 312 |
| Heart | 108 | 1,481 |
| Blood | 42 | 1,635 |
| Eye | 201 | 3,135 |

## Reading `05_query_genes.sql`

The opening statements select the database, set the query scope and populate a temporary table with the five targets. The default `gene` scope selects phenotype records by MGI ID. For a query restricted to assigned alleles and strains, fill in those values in the target table and set `@query_scope` to `'genotype'`. Section 2b uses the separately supplied `mouse_genotype_id` field.

| Section | How to read the output | Group 9 result in the gene-scope run |
| --- | --- | --- |
| **0a. Observed alleles and strains** | Lists allele and strain combinations from the phenotype table, with the record count and the count of nonmissing p-values. | Eight combinations. Four records have a missing allele: one for Apeh, one for Cyp2b13 and two for Trp53bp2. |
| **0b. Target match check** | Reports the number of phenotype rows matched by the current scope and the status of each target. | All five targets report `MATCHED`. The counts sum to **536**. |
| **1. Phenotype results** | Lists analysis IDs, parameter IDs and names, p-values, life stages, parameter groups and procedures. | **536 records with distinct analysis IDs** and **531 nonmissing p-values**. |
| **2a. Gene-level disease associations** | Matches by MGI ID and displays the disease term, DOID and human gene identifiers when a link is present. | All five targets appear. No gene-level disease match was found in the supplied data. |
| **2b. Direct genotype-level disease associations** | Checks `disease_genotype_links` using an exact mouse genotype ID. | With the default empty ID fields, the status is `Genotype ID not supplied`. |
| **3. Bespoke homology relationships** | Looks up mouse gene symbols in the supplied homology data and returns relationship type, species and identity percentage. The lookup is based on gene symbols. | Five one-to-one orthology records: Apeh has human and gorilla records, Lrrc51 has a human record, and Trp53bp2 has human and gorilla records. Cts6 and Cyp2b13 returned no matching mouse entries. |
| **4. Homology diagnostics** | Reports the number of matching mouse gene entries and counts relationships found on each side of the homology table. | The reported relationship counts agree with section 3 for these five targets. |

| Target | MGI ID | Phenotype records | Nonmissing p-values | Mouse entries in homology data | Homology records |
| --- | --- | ---: | ---: | ---: | ---: |
| Apeh | MGI:88041 | 89 | 88 | 1 | 2 |
| Cts6 | MGI:1889619 | 5 | 5 | 0 | 0 |
| Cyp2b13 | MGI:88599 | 256 | 255 | 0 | 0 |
| Lrrc51 | MGI:1916608 | 81 | 79 | 1 | 1 |
| Trp53bp2 | MGI:2138319 | 105 | 104 | 1 | 2 |

The final `DROP TEMPORARY TABLE` statement removes the session's temporary query target list after the result sets have been produced.

# 7BBG1003 Group 9 — IMPC MySQL database

The database combines IMPC mouse phenotype analyses, parameter and procedure metadata, Disease Ontology associations, LacZ tissue expression, and the Group 9 homology dataset. The SQL dump contains the schema and data. The entity–relationship diagram (ERD) shows how the tables are linked.

## Manually import the database in DBeaver

1. Connect to a MySQL 8.0 or later server in DBeaver. Create an empty database with a name of your choice. The example name matches the validation script's final query.

   ```sql
   CREATE DATABASE `impc_mouse_phenotype_restore3`
     CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
   ```

2. In DBeaver’s **Database Navigator**, right-click the empty database you just created and select **Tools → Restore database**. In the restore window, select the supplied `.sql` dump and click **Start**. Once the restore completes, refresh the database to see the imported tables.
3. With the imported database active, run `01_validate_data.sql`, `02_query_genes.sql`, and `03_review_parameter_groups.sql`. If you chose a different database name, change the last `FROM impc_mouse_phenotype_restore3.phenotype_lacz` in `01_validate_data.sql` to `FROM phenotype_lacz` so it uses the active schema. Run all of `02_query_genes.sql` in the same session because its result queries share a temporary table.

## SQL scripts and expected results

| Script | What it does | What to look for |
| --- | --- | --- |
| `01_validate_data.sql` | Reports tables, keys and indexes. Compares row counts with the Group 9 baseline and checks relationships, value ranges, missing values, procedure coverage, and the imported phenotype and LacZ data against the retained staging data. | The baseline is **17 tables**, including **27,971 phenotype analyses**, **13,912 disease information rows**, and **307,681 LacZ tissue entries**. Row-count checks should report `OK`, and integrity checks labelled `issue_count` should return zero. |
| `02_query_genes.sql` | Lists available allele and strain combinations and queries five configured targets. Returns phenotype analyses with p-values, parameter groups and procedures, plus disease associations, homology results and LacZ tissue statuses. | The default `genotype` scope matches by MGI ID, allele and strain. Use `gene` scope to include all phenotype analyses for each MGI ID. Direct genotype-level disease lookup uses the separately supplied `mouse_genotype_id`. |
| `03_review_parameter_groups.sql` | Lists current parameter-group memberships with catalogue names, procedures, observed names and analysis counts. Flags parameters with image-related names outside the Images group for manual review. | The baseline contains **479 memberships** across Blood, Brain, Eye, Heart, Images and Weight. The review reports candidates and leaves memberships unchanged. |

### Default genotype query results

Section 0b reports **532 matching phenotype analysis records** across the five targets. The default `genotype` scope matches each target by MGI ID, allele and strain. Section 0a also lists records with a blank allele, which fall outside these five configured genotypes.

| Target | Matching analysis records | Matching records with a p-value |
| --- | ---: | ---: |
| `Apeh` | 88 | 87 |
| `Cts6` | 5 | 5 |
| `Cyp2b13` | 255 | 254 |
| `Lrrc51` | 81 | 79 |
| `Trp53bp2` | 103 | 102 |

The phenotype output labels p-values below 0.05 as nominally significant. The gene-level disease lookup returned no matches for these five targets in the supplied data. The default genotype-level disease lookup reports `Genotype ID not supplied`. The supplied homology data contains one-to-one human and gorilla orthologues for `Apeh` and `Trp53bp2`, and a human orthologue for `Lrrc51`. The query displays the review status of each candidate MGI-to-Ensembl mapping.

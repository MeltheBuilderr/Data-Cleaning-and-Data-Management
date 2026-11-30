# IMPC Mouse Phenotype Explorer (Group 9)

I developed this R Shiny dashboard to explore the cleaned International Mouse Phenotyping Consortium (IMPC) knockout mouse data. It provides three interactive views: phenotype results for a selected genotype, genotype results for a selected phenotype, and an exploratory comparison of phenotype significance patterns using hierarchical clustering.

## Project files and folder structure

The intended layout in our group's GitHub repository is:

```text
Data-Cleaning-and-Data-Management/
├── files_clean_FINAL.csv
├── shiny_dashboard/
│   ├── app.R
│   └── SHINY_README.md
└── sql-YI/
    ├── 01_create_tables.sql
    ├── 02_create_indexes.sql
    ├── 03_import_data.sql
    ├── 04_validate_data.sql
    └── collaborator_queries.sql  # add after testing the queries
```

The cleaned IMPC file has **27,971 analysis records and 21 columns**. The original SQL scripts in `sql-YI` are the database team member's work; `collaborator_queries.sql` is the separate query file prepared for examining the collaborator-requested genes.

## How to run the Shiny dashboard

1. Download or clone the full repository so that `files_clean_FINAL.csv` and `shiny_dashboard` keep the folder structure shown above.
2. Open RStudio and install Shiny if needed: `install.packages("shiny")`.
3. Set the working directory to `shiny_dashboard`, open `app.R`, and click **Run App**. Alternatively, from that folder, run `shiny::runApp(".")`.
4. The app reads `../files_clean_FINAL.csv` when the CSV is in the repository root. The app can also accept a copy named `files_clean_FINAL.csv` or `files_clean_FINAL (2).csv` placed in the dashboard's working folder.

**Important:** The `app.R` uploaded to this folder must include the parent-folder CSV path (`../files_clean_FINAL.csv`) in its data-file selection code. If using the older local version of `app.R`, update that path before uploading and test it from this folder. The three Shiny views themselves do not require a MySQL connection.

## The three visualisations

### 1. Genotype Explorer

Select a knockout genotype, identified by its gene accession ID, allele and mouse strain, to view the associated phenotype analysis records. The plot displays `-log10(pvalue)` and lets users switch between significance thresholds of **p < 0.05** and **p < 0.0001**. Colours and a reference line show which records fall below the chosen threshold. A table displays phenotype names, mouse life stages, analysis IDs and original p-values.

### 2. Phenotype Explorer

Select a phenotype parameter to compare its analysis records across knockout genotypes. The graph highlights results with **p < 0.05** and provides scrollable labels for larger sets of records. A summary reports the number of analyses and distinct genotype combinations, while a table shows the underlying gene, allele, strain, analysis ID and p-value information.

### 3. Gene Clustering

This exploratory analysis compares one selected knockout genotype for each of six genes: **Nxn, Prkab1, Ap4e1, Rnf10, Dnase1l2 and Dbn1**. I first identified phenotype parameters measured in at least 100 genes, then selected parameters with enough observed results across the six chosen genotypes. Users can require coverage in **at least four, five or all six** genotypes.

The heatmap shows the individual phenotype significance-score patterns. The dendrogram shows the grouping from **average-linkage hierarchical clustering**, and the overlap table shows how many phenotype parameters each genotype pair actually shares.

## Why I used these methods

**Reactive filtering:** I used `reactive()` to update filtered records when the user changes a genotype, phenotype or clustering setting. This allows the relevant plot, summary and table to use the same selection.

**Transformed p-values:** `-log10(pvalue)` makes small p-values easier to distinguish on a graph: for example, p = 0.05 is approximately 1.30 and p = 0.001 is 3. A larger score means a smaller p-value, **not necessarily a larger biological effect**. Scores are capped at 50 for the first two plots and at 10 for clustering; p-values stored as zero are treated as capped scores, not exact zero probabilities.

**Hierarchical clustering:** I used hierarchical clustering rather than k-means because the aim was to explore how a small set of genotypes groups together without choosing the number of clusters in advance. The dendrogram shows the relationships produced by the selected distance and linkage methods.

**Missing measurements:** I retained unmeasured genotype–parameter combinations as missing (`NA`) instead of filling them with estimated values. These appear as grey heatmap cells. When the same genotype and parameter had several analyses, I used the median transformed score. Pairwise distances are calculated using only phenotype parameters observed in both genotypes, with a minimum overlap check.

**Heatmap and dendrogram:** The heatmap reveals which phenotype parameters contribute scores for each genotype, including missing measurements. The dendrogram summarises the overall grouping under the chosen distance method. Both are useful because the dendrogram alone does not show the underlying score pattern.

## MySQL database and SQL querying

The group has also developed a **separate MySQL database** for storing and querying the IMPC data. The main phenotype-results table is `phenotype_analysis`, and the database work is documented in the `sql-YI` scripts.

I prepared a separate **`collaborator_queries.sql`** file for exploring the five collaborator-requested genes: **Cyp2b13, Trp53bp2, Lrrc51, Cts6 and Apeh**. The queries are designed to:

- check the number of imported phenotype analysis records;
- summarise analysis counts, distinct genotype combinations, phenotype parameters and records with p < 0.05 for each requested gene;
- retrieve the underlying phenotype records, including alleles, strains, parameters, p-values and analysis IDs.

The query file is intended to be run against the populated `impc_mouse_phenotype_repro_test` database, for example using DBeaver. **Prepared SQL is not the same as verified execution:** query results should be checked against the database before they are reported as findings or the script is described as tested.

**Current integration:** The three Shiny visualisations load the cleaned **CSV**, not a live MySQL connection. SQL queries are a separate part of the workflow. A later enhancement could use `DBI` and `RMariaDB` to query MySQL from Shiny, but this should only be described as implemented after it has been connected and tested.

## Interpretation and limitations

- The exploration plots display **analysis records**, so repeated measurements can appear for the same phenotype or genotype.
- The clustering includes **six selected genotypes**, not every gene in the dataset, and should be interpreted as exploratory.
- Different genotype pairs may share different measured parameters. Their pairwise distances are therefore based on different overlaps, which may influence the clustering.
- A small p-value indicates stronger statistical evidence under the corresponding test, but does not establish effect magnitude, direction or biological importance.

## Reproducibility checks before submission

- Run `app.R` from the uploaded `shiny_dashboard` folder and check all three tabs, both genotype significance thresholds and all three clustering coverage options.
- Check that the app finds the cleaned CSV from the repository root and that no private database credentials are included in GitHub.
- Run the SQL queries against the populated MySQL database, retain the tested `.sql` script and verify key record counts before reporting SQL results.


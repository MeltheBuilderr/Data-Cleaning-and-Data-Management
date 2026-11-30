# IMPC Mouse Phenotype Explorer (Group 9)

I developed this R Shiny dashboard to explore the cleaned International Mouse Phenotyping Consortium (IMPC) knockout mouse dataset. The application provides three interactive views: phenotype results for a selected genotype, genotype results for a selected phenotype, and an exploratory comparison of phenotype significance patterns using hierarchical clustering.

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
    └── 04_validate_data.sql
```

The cleaned IMPC dataset contains **27,971 analysis records and 21 columns**.

The original SQL scripts in `sql-YI` were developed by the database team member. Separate collaborator-query scripts are being prepared and tested as part of the database-querying work.

## How to run the Shiny dashboard

1. Download or clone the complete GitHub repository, keeping `files_clean_FINAL.csv` in the repository root and `app.R` inside `shiny_dashboard`.
2. Open RStudio and install the Shiny package if necessary using `install.packages("shiny")`.
3. Set the working directory to `shiny_dashboard` and run `shiny::runApp(".")`. Alternatively, set the working directory to the repository root and run `shiny::runApp("shiny_dashboard")`.
4. The application automatically reads `../files_clean_FINAL.csv` when the dataset is stored in the repository root. It can also use `files_clean_FINAL.csv` or `files_clean_FINAL (2).csv` if either file is placed directly in the application's working directory.

The three Shiny visualisations use the cleaned CSV dataset and **do not require a MySQL connection**.

## The three visualisations

### 1. Genotype Explorer

The Genotype Explorer allows users to select a knockout genotype identified by its gene accession ID, allele and mouse strain.

Phenotype analysis records are displayed as **horizontal grey bar charts**, with each bar representing the transformed statistical significance score `-log10(pvalue)`.

A **red dashed vertical line** marks the selected significance threshold. Users can switch between:

- **p < 0.05**
- **p < 0.0001**

Bars extending beyond the threshold line indicate results meeting the selected significance criterion.

A summary displays the number of analysis records, distinct phenotype parameters and results with p < 0.05. The underlying results table provides phenotype names, mouse life stages, analysis IDs and original p-values.

The plot supports vertical scrolling when many analysis records are available.

### 2. Phenotype Explorer

The Phenotype Explorer allows users to select a phenotype parameter and compare its analysis records across different knockout genotypes.

Results are presented as **horizontal grey bars representing `-log10(pvalue)`**, with a **red dashed vertical line at p = 0.05**.

Bars extending beyond this line indicate results with p < 0.05.

The plot provides scrollable labels when many records are available.

A summary displays the number of analysis records and distinct genotype combinations. The underlying data table includes gene symbols, allele symbols, mouse strains, analysis IDs and original p-values.

### 3. Gene Clustering

This exploratory visualisation compares one selected knockout genotype for each of six genes:

**Nxn, Prkab1, Ap4e1, Rnf10, Dnase1l2 and Dbn1.**

I first identified phenotype parameters measured in at least 100 genes and then selected parameters with sufficient observed results across the six chosen genotypes.

Users can change the minimum coverage requirement to include phenotype parameters measured in:

- At least four of the six genotypes
- At least five of the six genotypes
- All six genotypes

The dashboard produces three complementary outputs.

**Phenotype-score heatmap:** Displays transformed p-value scores for each genotype–parameter combination. Grey cells indicate missing measurements.

**Hierarchical clustering dendrogram:** Shows how the six genotypes group together based on their patterns of phenotype significance scores, using average-linkage hierarchical clustering.

**Shared phenotype measurements table:** Shows the number of phenotype parameters available for each pair of genotypes, helping users assess how much data supports each comparison.

## Why I used these methods

### Reactive filtering

I used Shiny's `reactive()` function to update the data when users select a different genotype, phenotype parameter or clustering coverage setting.

This ensures that the relevant visualisation, summary and underlying results use the same filtered data.

### Horizontal bar charts

I used horizontal grey bar charts in the Genotype and Phenotype Explorers to make differences in transformed p-values easier to compare.

Horizontal bars also allow longer phenotype and genotype labels to be displayed alongside their associated results.

A red dashed vertical line provides a consistent visual reference for statistical significance. This allows users to identify results meeting the relevant threshold without relying on separate colour-coded categories.

### Transformed p-values

The first two plots use the transformation:

**Score = -log10(p-value)**

For example:

- p = 0.05 corresponds to approximately 1.30.
- p = 0.001 corresponds to 3.
- p = 0.0001 corresponds to 4.

A larger score indicates a smaller p-value and therefore stronger statistical evidence against the null hypothesis under the corresponding test. It does **not necessarily indicate a larger biological effect**.

To maintain readable plots, transformed scores are capped at 50 in the Genotype and Phenotype Explorers and at 10 in the clustering analysis.

P-values recorded as zero are treated as capped scores for visualisation rather than interpreted as exact zero probabilities.

### Hierarchical clustering

I selected hierarchical clustering rather than k-means because the purpose was to explore similarity patterns between a small number of genotypes without specifying the number of clusters in advance.

The application uses average-linkage hierarchical clustering.

For each genotype pair, the distance calculation compares transformed scores for phenotype parameters observed in both genotypes. The distance is calculated as the square root of the mean squared difference across their shared parameters.

The dendrogram illustrates the groupings produced by this distance measure and linkage method.

### Missing measurements

Unmeasured genotype–parameter combinations are retained as missing values (`NA`) rather than replaced with estimated values.

Missing measurements appear as grey cells in the heatmap.

When several analyses exist for the same selected genotype and parameter, their median transformed significance score is used.

Pairwise distances are calculated only from observed parameters shared by both genotypes. A minimum overlap check prevents comparisons where fewer than three shared measurements are available.

### Heatmap and dendrogram

The heatmap shows the underlying pattern of transformed phenotype significance scores, including missing measurements.

The dendrogram summarises how the selected genotypes group together under the chosen distance and linkage methods.

Both visualisations are included because the dendrogram alone does not reveal which parameters contribute to the observed score patterns.

## MySQL database and SQL querying

The group has developed a separate MySQL relational database for storing, organising and querying IMPC data.

The main phenotype-results table is `phenotype_analysis`, and the database structure, indexing, importing and validation scripts are documented in the `sql-YI` folder.

A separate SQL query script has been prepared to investigate the five collaborator-requested genes:

**Cyp2b13, Trp53bp2, Lrrc51, Cts6 and Apeh.**

The planned queries include:

- Checking the number of imported phenotype analysis records.
- Retrieving genotype information, including gene accession IDs, alleles and strains.
- Summarising analysis counts and distinct phenotype parameters.
- Examining original p-values and identifying records with p < 0.05.
- Investigating associated parameter groups, experimental procedures, disease associations and homology relationships where supported by the database.

These queries are intended to run against the populated `impc_mouse_phenotype_repro_test` database, for example through DBeaver.

**Prepared SQL is not equivalent to verified SQL execution.** The queries and their results must be tested against the populated database before any findings are presented as validated.

### Current Shiny–MySQL integration

The Shiny dashboard reads the cleaned CSV dataset directly rather than querying MySQL.

The MySQL database and SQL scripts form a separate component of the group workflow.

A future enhancement could connect Shiny to MySQL using the R packages `DBI` and `RMariaDB`, enabling direct retrieval of selected records. This functionality is not implemented in the current dashboard.

## Interpretation and limitations

Several limitations should be considered when interpreting the visualisations.

1. **Individual analysis records:** The Genotype and Phenotype Explorers display individual analysis records. Multiple records may therefore appear for the same genotype or phenotype parameter.

2. **Statistical significance versus effect size:** The transformed p-value represents statistical evidence rather than the direction or magnitude of a biological effect. Similar scores do not necessarily imply similar biological responses.

3. **Clustering scope:** The clustering analysis uses six preselected knockout genotypes rather than all genotypes in the dataset. Its findings are exploratory and should not be generalised to the entire IMPC dataset.

4. **Incomplete phenotype coverage:** Different genotype pairs may share different measured parameters. Their pairwise distances can therefore be based on different sets of observations, which may influence the resulting clustering.

5. **Missing values:** Some phenotype measurements and p-values are unavailable. These missing values are retained rather than imputed, and the analyses use available observations.

6. **Score capping:** Very small p-values are capped for visualisation, which improves readability but removes some distinctions between the smallest p-values.

7. **Database integration:** The dashboard currently uses a static cleaned CSV rather than a live MySQL connection. Changes made to the database are therefore not automatically reflected in the dashboard.

## Reproducibility checks before submission

Before submitting the project:

1. Download or clone the complete GitHub repository and confirm that the cleaned CSV is available at the documented path.
2. Run `app.R` from the `shiny_dashboard` folder and verify that all three tabs load correctly.
3. Check that the Genotype and Phenotype Explorers display horizontal grey bars with red dashed significance threshold lines.
4. Test both Genotype Explorer thresholds, p < 0.05 and p < 0.0001.
5. Check that the genotype and phenotype summaries update when the selected data changes.
6. Test the clustering coverage settings for at least four, five and all six genotypes.
7. Confirm that the heatmap, dendrogram and overlap table render correctly.
8. Verify that the original p-values in the underlying data tables correspond to the plotted scores.
9. Confirm that no private database credentials or sensitive connection information are included in the GitHub repository.
10. Execute the collaborator SQL queries against the populated MySQL database, check the resulting data and retain the tested SQL scripts for reproducibility.

## Summary

The IMPC Mouse Phenotype Explorer provides an interactive interface for investigating knockout mouse phenotype associations.

The two horizontal bar-chart explorers allow users to examine statistical significance patterns for selected genotypes and phenotypes, while hierarchical clustering provides an exploratory comparison of six knockout genotypes.

Together with the group's cleaned IMPC dataset and separate MySQL database, the dashboard supports reproducible data exploration and interpretation while making the limitations of p-value-based analysis explicit.

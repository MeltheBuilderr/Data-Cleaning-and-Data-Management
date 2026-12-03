# IMPC Data Cleaning – Group 9

## 1. Overview

I developed the R data-cleaning pipeline that consolidated 28,037 raw IMPC CSV files into a single validated dataset (files_clean_FINAL.csv, 27,971 records) for downstream database import and dashboard analysis. The workflow addressed inconsistent field names, malformed values, missing data, and duplicate records, using the IMPC Standard Operating Procedure (SOP) as the authoritative reference.

## 2. Software and Requirements

The data-cleaning workflow was performed using:

- R
- RStudio
- IMPC Standard Operating Procedure (SOP) - `IMPC_SOP_2026.csv`

Required R packages: [dplyr, stringr]

## 3. Input Data

The original IMPC dataset consisted of 28,037 individual CSV files, each representing one phenotype analysis record. Each file stored field names in the first column and values in the second, without a header row. The workflow also required IMPC_SOP_2026.csv as the reference for permitted values and data formats.

## 4. Data Cleaning Workflow

The cleaning process involved the following stages:

### 4.1 Data consolidation

Individual CSV files were read, transposed into a single-row format and combined into one dataset. Malformed columns resulting from inconsistent field names were investigated and corrected to restore the expected dataset structure.

### 4.2 Column and value standardisation

Column names and categorical values were checked against the IMPC SOP. Inconsistent spelling, punctuation and capitalisation were corrected where appropriate. Unmatched values were retained for further consideration rather than changed without supporting evidence.

### 4.3 p-value validation

The original `p_value` column was converted to numeric format and renamed `pvalue`. Values outside the permitted range of 0–1 were treated as missing (`NA`). Existing missing values were retained, and zero p-values were not removed.

### 4.4 Parameter ID standardisation

The original `parameter_stable_id` column was renamed `parameter_id`. Formatting inconsistencies and identifiable errors were corrected.

Missing parameter IDs were recovered where a `parameter_name` corresponded to a unique existing non-missing parameter ID within the dataset. Ambiguous mappings were excluded to avoid introducing unsupported assignments.

### 4.5 Gene symbol standardisation

Gene symbols were inspected for inconsistent capitalisation, punctuation and formatting. Corrections were made where supported by the available reference information, while legitimate unusual gene symbols were preserved.

### 4.6 Allele symbol standardisation

Allele symbols were checked for consistency with their corresponding gene symbols. Identifiable prefix mismatches, formatting errors, suffix inconsistencies and structural issues involving parentheses were investigated and corrected where appropriate. Ambiguous cases were checked against external reference information where available.

### 4.7 Missing values and duplicate investigation

Missing values were assessed to determine whether they could be reliably recovered. Values that could not be supported by the available information were retained as missing.

Potential duplicate records and alternative source-file versions were investigated. Records were compared before removal to avoid discarding valid phenotype information.

### 4.8 Final quality control

The cleaned dataset underwent final checks for column consistency, data types, p-value validity, parameter IDs, gene and allele symbol consistency, missing values and duplicate records.

## 5. Output

The cleaned dataset is saved as `files_clean_FINAL.csv` in the repository root. It contains 27,971 phenotype analysis records and is intended for subsequent database import and phenotype analysis.

## 6. How to Reproduce the Cleaning Workflow

1. Download or obtain the original IMPC phenotype CSV files.
2. Ensure that `IMPC_SOP_2026.csv` is available.
3. 3. Place the input files in the directory expected by the R script (the script uses `setwd("/Users/xxxxx/Desktop/DCDM")` — update this path to match your local setup), or update the file paths accordingly.
4. Open the data-cleaning script in RStudio.
5. Run the script to perform the cleaning workflow.
6. Check that `files_clean_FINAL.csv` has been generated successfully.

**Cleaning script:** [DataCleaning.R]

## 7. Database and dashboard integration

The cleaned dataset is used by two separate components of the group workflow:

MySQL database. The cleaned data were imported into a 13-table relational database; the schema, indexing, import and validation scripts are documented in the sql-YI folder.

RShiny dashboard. The shiny_dashboard/app.R application reads files_clean_FINAL.csv directly rather than querying MySQL, allowing the dashboard to run without a database connection.

## 8. Interpretation and limitations

Several limitations should be considered when using the cleaned dataset.

1. Unrecoverable missing values: Some missing values could not be confidently reconstructed. These remain as NA — 341 missing p-values, 277 missing parameter IDs, and 293 missing allele symbols. The dataset is therefore complete for most fields but not for all.
2. Ambiguous manual corrections: A small number of allele and gene symbols were corrected manually based on structural consistency with other records. Where external confirmation was possible (MGI, IMPC website), this was done; the remainder are documented as reasonable reconstructions rather than verified values.
3. Unmatched values retained: Some values could not be mapped to a permitted SOP value and were retained as-is. These represent either legitimate values not covered by the SOP or uncorrectable errors — the two cannot always be distinguished without external reference.
4. Narl alleles: Thirty allele symbols from the Narl consortium (Yod1<tm1bNarl> format) lack parentheses. These are valid MGI nomenclature but do not conform to the SOP's required (PROJECT) format. They were retained rather than removed or altered.
5. p-value zero handling: P-values of zero are retained as zero, distinguishing them from missing values. The dashboard treats these as capped scores for visualisation, not as exact zero probabilities.
6. SOP coverage: The SOP covers the fields it explicitly defines. Fields not covered by the SOP (e.g. source_file, analysis_id) were checked for consistency but not standardised against an external reference.

## 9. Notes

- The IMPC SOP was used as the reference for standardising relevant fields and permitted values.
- Missing values were not automatically imputed.
- Corrections were made only where supported by the available dataset or reference information.
- The final cleaned dataset was prepared for subsequent use in the group's MySQL database and RShiny dashboard.
- A small number of allele symbols (30 records, all from the Narl consortium) do not include parentheses. These are valid MGI nomenclature but do not conform to the IMPC SOP format; they were retained rather than removed.

## 10. Summary

The pipeline produces a single validated dataset for use by the group's database and dashboard, using the IMPC SOP as the reference standard. Cleaning decisions, justifications and limitations are documented in the group report.

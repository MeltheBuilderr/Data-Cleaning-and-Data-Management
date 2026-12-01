# IMPC Data Cleaning – Group 9

## 1. Overview

This repository contains the R scripts used to clean and prepare pre-analysed phenotype association data obtained from the International Mouse Phenotyping Consortium (IMPC).

The original dataset consisted of 28,037 individual CSV files containing phenotype analysis records. The purpose of the data-cleaning process was to consolidate these files into a single structured dataset, correct inconsistencies, standardise data fields and improve data quality for subsequent database development and analysis.

## 2. Software and Requirements

The data-cleaning workflow was performed using:

- R
- RStudio
- IMPC Standard Operating Procedure (SOP) - `IMPC_SOP_2026.csv`

Required R packages: [dplyr, stringr]

## 3. Input Data

**Input files required:**
- Original IMPC phenotype analysis CSV files.
- `IMPC_SOP_2026.csv`.

## 4. Data Cleaning Workflow

The cleaning process involved the following stages:

### 4.1 Data consolidation

Individual CSV files were read, transposed into a single-row format and combined into one dataset. Malformed columns resulting from inconsistent field names were investigated and corrected to restore the expected dataset structure.

### 4.2 Column and value standardisation

Column names and categorical values were checked against the IMPC SOP. Inconsistent spelling, punctuation and capitalisation were corrected where appropriate. Unmatched values were retained for further consideration rather than changed without supporting evidence.

### 4.3 P-value validation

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

## 7. Notes

- The IMPC SOP was used as the reference for standardising relevant fields and permitted values.
- Missing values were not automatically imputed.
- Corrections were made only where supported by the available dataset or reference information.
- The final cleaned dataset was prepared for subsequent use in the group's MySQL database and RShiny dashboard.
- A small number of allele symbols (30 records, all from the Narl consortium) do not include parentheses. These are valid MGI nomenclature but do not conform to the IMPC SOP format; they were retained rather than removed.


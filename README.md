# Data-Cleaning-and-Data-Management
A collaborative data management project using IMPC datasets, focusing on data extraction, cleaning, MySQL database development, and interactive RShiny visualisation.
# Group 9 – IMPC Mouse Phenotype Data: Data Cleaning and Data Management

Database name: impc_mouse_phenotype_restore2 (restored from the group9_database dump in sql-YI; the name can be changed when restoring)

## Repository structure

| Folder / file | Contents |
|---|---|
| `Raw group 9 data/` | Original supplied data: `group9_data.zip` (28,037 single-record CSVs), IMPC SOP, parameter description, procedure file, bespoke task files and `group9_query_genes.csv` |
| `Data Cleaning/` | `clean_main_data.R` (cleaning script for the phenotype CSVs) and notes |
| `files_clean_FINAL.csv` | Cleaned phenotype dataset (27,971 records), the output of `clean_main_data.R`; read by the Shiny app |
| `Disease_information.txt` | Raw disease association file |
| `final_data/` | Cleaned tables prepared for the database (main data, disease, parameter, procedure and homology files) |
| `sql-YI/` | SQL scripts for database creation, import, validation and queries, plus validation notes |
| `shiny_dashboard/` | RShiny dashboard (`App.R`) and its README |

## How to reproduce

1. Unzip `Raw group 9 data/group9_data.zip`.
2. Open the repository folder as the working directory in RStudio and run `Data Cleaning/clean_main_data.R`. Check that `data_path` in the script points to the unzipped CSVs. It writes `files_clean_FINAL.csv`.
3. Run the SQL scripts in `sql-YI/` in order to create, populate and validate the database.
4. Run `shiny_dashboard/App.R`. It reads `files_clean_FINAL.csv` from the repository root.

## Notes

- Missing values (p-values, parameter IDs, allele symbols) were not imputed; they were left as NA.
- The database was loaded from final_data/files_clean_FINAL_cleaned.csv, a further-processed copy of files_clean_FINAL.csv prepared by Y.H.

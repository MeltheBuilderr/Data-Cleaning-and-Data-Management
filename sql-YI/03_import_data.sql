-- Group 9 | 03 | Import or complete the normalized release
-- Use MySQL with the tables and indexes from scripts 01 and 02.
-- Set the target schema in the USE statement below. Run 01 and 02 first for a new schema.
-- Prepare stg_phenotype_analysis from final_data/final_main_data.csv and commit it.
-- The GitHub Actions workflow prepares staging automatically.
-- For manual staging: use UTF-8, commas, double quotes and all 21 header names.
-- Use SQL NULL for empty or NA in nullable columns. Keep genuine numeric zeros.
-- Confirm 27971 staged rows, then execute this script from the repository root
-- with the MySQL client and server both allowing LOAD DATA LOCAL INFILE.
-- In DBeaver, use the full local paths to the six CSVs in the downloaded repository.
-- If it stops after START TRANSACTION, run ROLLBACK in that same session.
-- Use one import session at a time. After GROUP9_IMPORT_VERIFIED, run 04 for the full audit.
-- Re-running fills only missing keys. If existing data conflicts with the source,
-- inspect the failed check before making any corrections.

USE impc_mouse_phenotype_restore3;

SET SESSION FOREIGN_KEY_CHECKS = 1;

-- Step 1. Set up checks and import the six supporting files.
DROP TEMPORARY TABLE IF EXISTS
    stg_disease_information,
    stg_disease_genotype_links,
    stg_impc_parameter_description,
    stg_impc_procedure,
    stg_homology_genes,
    stg_homology_relationships,
    stg_import_assertion,
    stg_import_diagnostics;
SET SESSION time_zone = '+00:00';
SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE TEMPORARY TABLE stg_disease_information LIKE disease_information;
CREATE TEMPORARY TABLE stg_disease_genotype_links LIKE disease_genotype_links;
CREATE TEMPORARY TABLE stg_impc_parameter_description LIKE impc_parameter_description;
CREATE TEMPORARY TABLE stg_impc_procedure LIKE impc_procedure;
CREATE TEMPORARY TABLE stg_homology_genes LIKE homology_genes;
CREATE TEMPORARY TABLE stg_homology_relationships LIKE homology_relationships;
CREATE TEMPORARY TABLE stg_import_assertion (
    check_name VARCHAR(100) PRIMARY KEY,
    issues BIGINT NOT NULL,
    CONSTRAINT chk_group9_import_zero_issues CHECK (issues = 0)
) ENGINE=InnoDB;

-- Results show the failing check before an assertion stops the script.
CREATE TEMPORARY TABLE stg_import_diagnostics (
    check_name VARCHAR(100) PRIMARY KEY,
    expected_rows BIGINT NOT NULL,
    actual_rows BIGINT NOT NULL,
    warnings BIGINT NOT NULL DEFAULT 0
) ENGINE=InnoDB;

SELECT DATABASE() AS target_schema,
       (SELECT COUNT(*) FROM stg_phenotype_analysis) AS main_staged_rows;

START TRANSACTION;

-- Confirm the staging snapshot has the expected row count and valid keys.
INSERT INTO stg_import_assertion (check_name, issues)
SELECT 'manual_phenotype_snapshot',
       ABS(COUNT(*) - 27971)
       + COALESCE(SUM(analysis_id IS NULL OR TRIM(analysis_id) = ''
                      OR gene_accession_id IS NULL OR TRIM(gene_accession_id) = ''
                      OR pvalue < 0 OR pvalue > 1), 0)
FROM stg_phenotype_analysis;

-- Load the six CSVs into temporary tables before copying any rows.
LOAD DATA LOCAL INFILE 'final_data/IMPC_parameter_description.csv'
INTO TABLE stg_impc_parameter_description
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(@orig_id, @name, @description, @parameter_id)
SET impc_parameter_orig_id = CAST(NULLIF(TRIM(@orig_id), '') AS UNSIGNED),
    parameter_name = NULLIF(TRIM(@name), ''),
    parameter_description = NULLIF(NULLIF(TRIM(@description), ''), 'NA'),
    parameter_id = NULLIF(TRIM(TRAILING '\r' FROM TRIM(@parameter_id)), '');
GET DIAGNOSTICS @parameter_load_warnings = NUMBER;
SHOW WARNINGS LIMIT 10;

LOAD DATA LOCAL INFILE 'final_data/Disease_information.csv'
INTO TABLE stg_disease_information
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(@human_gene_symbol, @human_gene_name, @hgnc_id, @disease_ontology_term,
 @doid, @mouse_genotype_ids, @mouse_gene_symbol, @mgi_mouse_gene_id)
SET human_gene_symbol = NULLIF(TRIM(@human_gene_symbol), ''),
    human_gene_name = NULLIF(TRIM(@human_gene_name), ''),
    hgnc_id = NULLIF(TRIM(@hgnc_id), ''),
    disease_ontology_term = NULLIF(TRIM(@disease_ontology_term), ''),
    doid = NULLIF(TRIM(@doid), ''),
    mouse_genotype_ids_raw = NULLIF(NULLIF(TRIM(@mouse_genotype_ids), ''), 'NA'),
    mouse_gene_symbol = NULLIF(TRIM(@mouse_gene_symbol), ''),
    mgi_mouse_gene_id = NULLIF(TRIM(TRAILING '\r' FROM TRIM(@mgi_mouse_gene_id)), '');
GET DIAGNOSTICS @disease_load_warnings = NUMBER;
SHOW WARNINGS LIMIT 10;

LOAD DATA LOCAL INFILE 'final_data/disease_genotype_links.csv'
INTO TABLE stg_disease_genotype_links
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(@doid, @mouse_genotype_id)
SET doid = NULLIF(TRIM(@doid), ''),
    mouse_genotype_id = NULLIF(TRIM(TRAILING '\r' FROM TRIM(@mouse_genotype_id)), '');
GET DIAGNOSTICS @disease_link_load_warnings = NUMBER;
SHOW WARNINGS LIMIT 10;

LOAD DATA LOCAL INFILE 'final_data/IMPC_procedure.csv'
INTO TABLE stg_impc_procedure
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(@name, @description, @is_mandatory, @orig_id)
SET impc_parameter_orig_id = CAST(
        NULLIF(TRIM(TRAILING '\r' FROM TRIM(@orig_id)), '') AS UNSIGNED
    ),
    procedure_name = NULLIF(TRIM(@name), ''),
    procedure_description = NULLIF(NULLIF(TRIM(@description), ''), 'NA'),
    is_mandatory = CASE UPPER(TRIM(@is_mandatory))
        WHEN 'TRUE' THEN 1
        WHEN 'FALSE' THEN 0
        ELSE NULL
    END;
GET DIAGNOSTICS @procedure_load_warnings = NUMBER;
SHOW WARNINGS LIMIT 10;

LOAD DATA LOCAL INFILE 'final_data/bespoke_homology_genes.csv'
INTO TABLE stg_homology_genes
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(@ensembl_gene_id, @species, @gene_name)
SET ensembl_gene_id = NULLIF(TRIM(@ensembl_gene_id), ''),
    species = NULLIF(TRIM(@species), ''),
    gene_name = NULLIF(NULLIF(TRIM(TRAILING '\r' FROM TRIM(@gene_name)), ''), 'NA');
GET DIAGNOSTICS @homology_gene_load_warnings = NUMBER;
SHOW WARNINGS LIMIT 10;

LOAD DATA LOCAL INFILE 'final_data/bespoke_homology_relationships.csv'
INTO TABLE stg_homology_relationships
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(@query_gene_id, @query_species, @target_gene_id, @target_species,
 @last_common_ancestor, @homology_type, @target_identity_percent, @source_file)
SET query_gene_id = NULLIF(TRIM(@query_gene_id), ''),
    query_species = NULLIF(TRIM(@query_species), ''),
    target_gene_id = NULLIF(TRIM(@target_gene_id), ''),
    target_species = NULLIF(TRIM(@target_species), ''),
    last_common_ancestor = NULLIF(TRIM(@last_common_ancestor), ''),
    homology_type = NULLIF(TRIM(@homology_type), ''),
    target_identity_percent = CAST(NULLIF(TRIM(@target_identity_percent), '') AS DECIMAL(7,4)),
    source_file = NULLIF(TRIM(TRAILING '\r' FROM TRIM(@source_file)), '');
GET DIAGNOSTICS @homology_rel_load_warnings = NUMBER;
SHOW WARNINGS LIMIT 10;

-- LOCAL may downgrade invalid data or duplicate keys to warnings.
INSERT INTO stg_import_diagnostics (check_name, expected_rows, actual_rows, warnings)
SELECT 'IMPC_parameter_description.csv', 5311, COUNT(*), @parameter_load_warnings
FROM stg_impc_parameter_description
UNION ALL
SELECT 'Disease_information.csv', 13912, COUNT(*), @disease_load_warnings
FROM stg_disease_information
UNION ALL
SELECT 'disease_genotype_links.csv', 7339, COUNT(*), @disease_link_load_warnings
FROM stg_disease_genotype_links
UNION ALL
SELECT 'IMPC_procedure.csv', 5311, COUNT(*), @procedure_load_warnings
FROM stg_impc_procedure
UNION ALL
SELECT 'bespoke_homology_genes.csv', 59792, COUNT(*), @homology_gene_load_warnings
FROM stg_homology_genes
UNION ALL
SELECT 'bespoke_homology_relationships.csv', 50663, COUNT(*), @homology_rel_load_warnings
FROM stg_homology_relationships;

SELECT 'supporting_csvs' AS checkpoint, check_name AS csv_file,
       expected_rows, actual_rows, warnings,
       CASE
           WHEN actual_rows <> expected_rows THEN 'ROW COUNT MISMATCH'
           WHEN warnings > 0 THEN 'REVIEW WARNINGS'
           ELSE 'OK'
       END AS status
FROM stg_import_diagnostics
WHERE expected_rows > 0
ORDER BY check_name;

INSERT INTO stg_import_assertion (check_name, issues)
SELECT check_name, ABS(actual_rows - expected_rows)
FROM stg_import_diagnostics
WHERE expected_rows > 0;

-- Add required parent IDs before inserting the supporting metadata.
INSERT INTO mouse_genes (mgi_mouse_gene_id)
SELECT DISTINCT s.mgi_mouse_gene_id
FROM stg_disease_information AS s
WHERE NOT EXISTS (
    SELECT 1 FROM mouse_genes AS d WHERE d.mgi_mouse_gene_id = s.mgi_mouse_gene_id
);

INSERT INTO diseases (doid)
SELECT s.doid
FROM (
    SELECT doid FROM stg_disease_information
    UNION DISTINCT
    SELECT doid FROM stg_disease_genotype_links
) AS s
WHERE NOT EXISTS (
    SELECT 1 FROM diseases AS d WHERE d.doid = s.doid
);

INSERT INTO phenotype_parameters (parameter_id)
SELECT DISTINCT s.parameter_id
FROM stg_impc_parameter_description AS s
WHERE NOT EXISTS (
    SELECT 1 FROM phenotype_parameters AS d WHERE d.parameter_id = s.parameter_id
);

-- Add only missing rows, using each supporting table's declared unique key.
INSERT INTO impc_parameter_description (
    impc_parameter_orig_id, parameter_name, parameter_description, parameter_id
)
SELECT
    s.impc_parameter_orig_id, s.parameter_name, s.parameter_description, s.parameter_id
FROM stg_impc_parameter_description AS s
WHERE NOT EXISTS (
    SELECT 1 FROM impc_parameter_description AS d
    WHERE d.impc_parameter_orig_id = s.impc_parameter_orig_id
);

INSERT INTO disease_information (
    hgnc_id, doid, mgi_mouse_gene_id, human_gene_symbol, human_gene_name, disease_ontology_term,
    mouse_genotype_ids_raw, mouse_gene_symbol
)
SELECT
    s.hgnc_id, s.doid, s.mgi_mouse_gene_id, s.human_gene_symbol, s.human_gene_name,
    s.disease_ontology_term, s.mouse_genotype_ids_raw, s.mouse_gene_symbol
FROM stg_disease_information AS s
WHERE NOT EXISTS (
    SELECT 1 FROM disease_information AS d
    WHERE d.hgnc_id = s.hgnc_id
      AND d.doid = s.doid
      AND d.mgi_mouse_gene_id = s.mgi_mouse_gene_id
)
ORDER BY s.disease_information_id;

INSERT INTO disease_genotype_links (
    doid, mouse_genotype_id
)
SELECT
    s.doid, s.mouse_genotype_id
FROM stg_disease_genotype_links AS s
WHERE NOT EXISTS (
    SELECT 1 FROM disease_genotype_links AS d
    WHERE d.doid = s.doid
      AND d.mouse_genotype_id = s.mouse_genotype_id
);

INSERT INTO impc_procedure (
    impc_parameter_orig_id, procedure_name, procedure_description, is_mandatory
)
SELECT
    s.impc_parameter_orig_id, s.procedure_name, s.procedure_description, s.is_mandatory
FROM stg_impc_procedure AS s
WHERE NOT EXISTS (
    SELECT 1 FROM impc_procedure AS d
    WHERE d.impc_parameter_orig_id = s.impc_parameter_orig_id
);

INSERT INTO homology_genes (
    ensembl_gene_id, species, gene_name
)
SELECT
    s.ensembl_gene_id, s.species, s.gene_name
FROM stg_homology_genes AS s
WHERE NOT EXISTS (
    SELECT 1 FROM homology_genes AS d
    WHERE d.ensembl_gene_id = s.ensembl_gene_id
);

INSERT INTO homology_relationships (
    query_gene_id, query_species, target_gene_id, target_species, homology_type,
    last_common_ancestor, target_identity_percent, source_file
)
SELECT
    s.query_gene_id, s.query_species, s.target_gene_id, s.target_species, s.homology_type,
    s.last_common_ancestor, s.target_identity_percent, s.source_file
FROM stg_homology_relationships AS s
WHERE NOT EXISTS (
    SELECT 1 FROM homology_relationships AS d
    WHERE d.query_gene_id = s.query_gene_id
      AND d.query_species = s.query_species
      AND d.target_gene_id = s.target_gene_id
      AND d.target_species = s.target_species
      AND d.homology_type = s.homology_type
);

-- Report missing or changed source records before the zero-issue check.
INSERT INTO stg_import_diagnostics (check_name, expected_rows, actual_rows)
SELECT 'impc_parameter_description_source_mismatch', 0, COUNT(*)
FROM stg_impc_parameter_description AS s
LEFT JOIN impc_parameter_description AS d
  ON d.impc_parameter_orig_id = s.impc_parameter_orig_id
WHERE d.impc_parameter_orig_id IS NULL
   OR NOT (
       CAST(JSON_ARRAY(
           s.impc_parameter_orig_id, s.parameter_name, s.parameter_description, s.parameter_id
       ) AS BINARY) <=> CAST(JSON_ARRAY(
           d.impc_parameter_orig_id, d.parameter_name, d.parameter_description, d.parameter_id
       ) AS BINARY)
   )
UNION ALL
SELECT 'disease_information_source_mismatch', 0, COUNT(*)
FROM stg_disease_information AS s
LEFT JOIN disease_information AS d
  ON d.hgnc_id = s.hgnc_id
      AND d.doid = s.doid
      AND d.mgi_mouse_gene_id = s.mgi_mouse_gene_id
WHERE d.hgnc_id IS NULL
   OR NOT (
       CAST(JSON_ARRAY(
           s.hgnc_id, s.doid, s.mgi_mouse_gene_id, s.human_gene_symbol, s.human_gene_name,
           s.disease_ontology_term, s.mouse_genotype_ids_raw, s.mouse_gene_symbol
       ) AS BINARY) <=> CAST(JSON_ARRAY(
           d.hgnc_id, d.doid, d.mgi_mouse_gene_id, d.human_gene_symbol, d.human_gene_name,
           d.disease_ontology_term, d.mouse_genotype_ids_raw, d.mouse_gene_symbol
       ) AS BINARY)
   )
UNION ALL
SELECT 'disease_genotype_links_source_mismatch', 0, COUNT(*)
FROM stg_disease_genotype_links AS s
LEFT JOIN disease_genotype_links AS d
  ON d.doid = s.doid
      AND d.mouse_genotype_id = s.mouse_genotype_id
WHERE d.doid IS NULL
   OR NOT (
       CAST(JSON_ARRAY(
           s.doid, s.mouse_genotype_id
       ) AS BINARY) <=> CAST(JSON_ARRAY(
           d.doid, d.mouse_genotype_id
       ) AS BINARY)
   )
UNION ALL
SELECT 'impc_procedure_source_mismatch', 0, COUNT(*)
FROM stg_impc_procedure AS s
LEFT JOIN impc_procedure AS d
  ON d.impc_parameter_orig_id = s.impc_parameter_orig_id
WHERE d.impc_parameter_orig_id IS NULL
   OR NOT (
       CAST(JSON_ARRAY(
           s.impc_parameter_orig_id, s.procedure_name, s.procedure_description, s.is_mandatory
       ) AS BINARY) <=> CAST(JSON_ARRAY(
           d.impc_parameter_orig_id, d.procedure_name, d.procedure_description, d.is_mandatory
       ) AS BINARY)
   )
UNION ALL
SELECT 'homology_genes_source_mismatch', 0, COUNT(*)
FROM stg_homology_genes AS s
LEFT JOIN homology_genes AS d
  ON d.ensembl_gene_id = s.ensembl_gene_id
WHERE d.ensembl_gene_id IS NULL
   OR NOT (
       CAST(JSON_ARRAY(
           s.ensembl_gene_id, s.species, s.gene_name
       ) AS BINARY) <=> CAST(JSON_ARRAY(
           d.ensembl_gene_id, d.species, d.gene_name
       ) AS BINARY)
   )
UNION ALL
SELECT 'homology_relationships_source_mismatch', 0, COUNT(*)
FROM stg_homology_relationships AS s
LEFT JOIN homology_relationships AS d
  ON d.query_gene_id = s.query_gene_id
      AND d.query_species = s.query_species
      AND d.target_gene_id = s.target_gene_id
      AND d.target_species = s.target_species
      AND d.homology_type = s.homology_type
WHERE d.query_gene_id IS NULL
   OR NOT (
       CAST(JSON_ARRAY(
           s.query_gene_id, s.query_species, s.target_gene_id, s.target_species,
           s.homology_type, s.last_common_ancestor, s.target_identity_percent, s.source_file
       ) AS BINARY) <=> CAST(JSON_ARRAY(
           d.query_gene_id, d.query_species, d.target_gene_id, d.target_species,
           d.homology_type, d.last_common_ancestor, d.target_identity_percent, d.source_file
       ) AS BINARY)
   );

SELECT check_name, actual_rows AS issues
FROM stg_import_diagnostics
WHERE check_name LIKE '%source_mismatch'
ORDER BY check_name;

INSERT INTO stg_import_assertion (check_name, issues)
SELECT check_name, actual_rows
FROM stg_import_diagnostics
WHERE check_name LIKE '%source_mismatch';

-- In the manual import these two small nonzero values appeared as zero.
-- Restore the exact values from files_clean_FINAL_cleaned.csv by analysis ID.
-- Only repair rows that still contain the confirmed incorrect value.
UPDATE stg_phenotype_analysis
SET pvalue = 8.74196145170343e-82
WHERE analysis_id IN ('an1809018620', 'an6304411333')
  AND pvalue = 0;

SELECT ROW_COUNT() AS staging_pvalues_recovered_from_source_csv;

UPDATE phenotype_analysis AS p
JOIN stg_phenotype_analysis AS s USING (analysis_id)
SET p.pvalue = s.pvalue
WHERE p.analysis_id IN ('an1809018620', 'an6304411333')
  AND p.pvalue = 0
  AND s.pvalue = 8.74196145170343e-82;

SELECT ROW_COUNT() AS existing_analysis_pvalues_recovered_from_source_csv;

INSERT INTO stg_import_assertion (check_name, issues)
SELECT 'source_pvalues_restored', ABS(COUNT(*) - 2)
FROM stg_phenotype_analysis
WHERE analysis_id IN ('an1809018620', 'an6304411333')
  AND pvalue = 8.74196145170343e-82;

SELECT COUNT(*) - COUNT(pvalue), COUNT(*) - COUNT(parameter_id),
       COUNT(*) - COUNT(allele_symbol), COUNT(CASE WHEN pvalue = 0 THEN 1 END),
       SUM((lacz_blood IS NULL)
           + (lacz_brain IS NULL)
           + (lacz_colon IS NULL)
           + (lacz_eye IS NULL)
           + (lacz_heart IS NULL)
           + (lacz_kidney IS NULL)
           + (lacz_liver IS NULL)
           + (lacz_lung IS NULL)
           + (lacz_skeletal_muscle IS NULL)
           + (lacz_skin IS NULL)
           + (lacz_vascular_system IS NULL))
INTO @missing_p, @missing_parameter, @missing_allele, @zero_p, @null_lacz
FROM stg_phenotype_analysis;

SELECT @missing_p AS missing_pvalues, @missing_parameter AS missing_parameter_ids,
       @missing_allele AS missing_alleles, @zero_p AS zero_pvalues, @null_lacz AS missing_lacz_cells;

INSERT INTO stg_import_assertion (check_name, issues) VALUES
    ('main_csv_missing_pvalues', ABS(@missing_p - 341)),
    ('main_csv_missing_parameter_ids', ABS(@missing_parameter - 193)),
    ('main_csv_missing_alleles', ABS(@missing_allele - 291)),
    ('main_csv_numeric_zero_pvalues', ABS(@zero_p - 201)),
    ('main_csv_missing_lacz_cells', ABS(@null_lacz - 3071));

INSERT INTO parameter_groups (group_name, group_description)
SELECT seed.group_name, seed.group_description
FROM (
    SELECT 'Weight' AS group_name, 'Body weight measurements' AS group_description
    UNION ALL SELECT 'Images', 'Imaging-related parameters'
    UNION ALL SELECT 'Brain', 'Brain and brain-region parameters, including LacZ expression, development, morphology and pathology'
    UNION ALL SELECT 'Heart', 'Cardiac measurements'
    UNION ALL SELECT 'Blood', 'Haematology: blood cell counts, differential counts, haemoglobin and red cell and platelet indices'
    UNION ALL SELECT 'Eye', 'Eye and optic nerve-related expression, development, morphology, pathology, ophthalmic measurements and images'
) AS seed
WHERE NOT EXISTS (
    SELECT 1 FROM parameter_groups AS d WHERE d.group_name = seed.group_name
);
INSERT INTO parameter_group_members (parameter_group_id, parameter_id)
SELECT DISTINCT g.parameter_group_id, d.parameter_id
FROM parameter_groups AS g
CROSS JOIN impc_parameter_description AS d
WHERE NOT EXISTS (
    SELECT 1 FROM parameter_group_members AS m
    WHERE m.parameter_group_id = g.parameter_group_id AND m.parameter_id = d.parameter_id
)
  AND (
      (
          g.group_name = 'Images'
          AND d.parameter_id IN (
              'IMPC_ALZ_075_001', 'IMPC_ALZ_076_001', 'IMPC_ALZ_099_001',
              'IMPC_CSD_085_001', 'IMPC_ECG_025_001', 'IMPC_ECH_025_001',
              'IMPC_ELZ_063_001', 'IMPC_ELZ_064_001', 'IMPC_ELZ_087_001',
              'IMPC_EYE_050_001', 'IMPC_EYE_051_001', 'IMPC_GEL_044_001',
              'IMPC_GEM_049_001', 'IMPC_GEO_050_001', 'IMPC_GEP_064_001',
              'IMPC_GPL_007_001', 'IMPC_GPM_007_001', 'IMPC_GPO_007_001',
              'IMPC_GPP_007_001', 'IMPC_HIS_177_001', 'IMPC_PAT_057_001',
              'IMPC_PAT_057_002', 'IMPC_WEL_003_001', 'IMPC_XRY_034_001',
              'IMPC_XRY_048_001', 'IMPC_XRY_049_001', 'IMPC_XRY_050_001',
              'IMPC_XRY_051_001', 'IMPC_XRY_052_001'
          )
      ) OR (
          g.group_name = 'Brain'
          AND (
              (
                  LOWER(d.parameter_name) REGEXP
                      'brain|cerebr|cerebell|hippocamp|cortex|cortical|hypothalam|thalam|striat|olfactory bulb|corpus callosum'
                  AND d.parameter_id <> 'IMPC_EMO_080_001'
              )
              OR d.parameter_id IN (
                  'IMPC_EMA_040_001', 'IMPC_EMA_041_001', 'IMPC_EMA_042_001',
                  'IMPC_EMA_043_001', 'IMPC_EMA_046_001', 'IMPC_EMA_145_001',
                  'IMPC_EML_019_001', 'IMPC_EML_022_001', 'IMPC_EML_025_001',
                  'IMPC_EMO_018_001', 'IMPC_EMO_020_001', 'IMPC_EMO_033_001',
                  'IMPC_EMO_034_001', 'IMPC_EMO_083_001', 'IMPC_EOL_014_001',
                  'IMPC_EOL_017_001', 'IMPC_EOL_020_001'
              )
          )
      ) OR (
          g.group_name = 'Heart'
          AND LEFT(d.parameter_id, 9) <> 'IMPC_EXD_'
          AND (
              LOWER(d.parameter_name) REGEXP
                  'heart|cardiac|aort|atrium|atrial|atrioventricular|interventricular septum'
              OR d.parameter_id REGEXP '^IMPC_ECG_(00[2-9]|01[0-5]|025|028|029|031)_[0-9]{3}$'
              OR d.parameter_id REGEXP '^IMPC_ECH_(00[1-9]|01[0-3]|015|016|017|025)_[0-9]{3}$'
          )
      ) OR (
          g.group_name = 'Blood'
          AND d.parameter_id REGEXP '^IMPC_HEM_(00[1-8]|019|027|029|03[0-9]|040)_001$'
      ) OR (
          g.group_name = 'Eye'
          AND (
              d.parameter_id REGEXP
                  '^IMPC_EYE_(00[1-9]|01[0-9]|02[0-9]|05[0-9]|06[0-9]|07[0-9]|08[0-8]|09[0-2])_[0-9]{3}$'
              OR (
                  LEFT(d.parameter_id, 9) <> 'IMPC_EYE_'
                  AND LOWER(d.parameter_name) REGEXP
                      'eye|retina|cornea|lens|optic|ocular|pupil|iris|sclera|choroid'
                  AND LOWER(d.parameter_name) NOT LIKE '%choroid plexus%'
                  AND d.parameter_id NOT IN (
                      'IMPC_ABR_016_001', 'IMPC_ALZ_039_001', 'IMPC_PAT_036_001'
                  )
              )
          )
      )
  );
-- Step 2. Populate the normalized tables from the committed main snapshot.
-- The main CSV was loaded through DBeaver before this script started.
INSERT INTO mouse_genes (mgi_mouse_gene_id)
SELECT DISTINCT s.gene_accession_id
FROM stg_phenotype_analysis AS s
LEFT JOIN mouse_genes AS g ON g.mgi_mouse_gene_id = s.gene_accession_id
WHERE g.mgi_mouse_gene_id IS NULL;
INSERT INTO phenotype_parameters (parameter_id)
SELECT DISTINCT s.parameter_id
FROM stg_phenotype_analysis AS s
LEFT JOIN phenotype_parameters AS p ON p.parameter_id = s.parameter_id
WHERE s.parameter_id IS NOT NULL AND p.parameter_id IS NULL;
INSERT INTO mouse_alleles (mgi_mouse_gene_id, allele_symbol)
SELECT DISTINCT s.gene_accession_id, s.allele_symbol
FROM stg_phenotype_analysis AS s
WHERE s.allele_symbol IS NOT NULL
  AND NOT EXISTS (
      SELECT 1 FROM mouse_alleles AS a
      WHERE a.mgi_mouse_gene_id = s.gene_accession_id AND a.allele_symbol = s.allele_symbol
  );
INSERT INTO phenotype_analysis (
    analysis_id, gene_accession_id, gene_symbol, allele_symbol, strain_name,
    parameter_id, pvalue, parameter_name, mouse_life_stage, source_file
)
SELECT
    analysis_id, gene_accession_id, gene_symbol, allele_symbol, strain_name,
    parameter_id, pvalue, parameter_name, mouse_life_stage, source_file
FROM stg_phenotype_analysis AS s
WHERE NOT EXISTS (
    SELECT 1 FROM phenotype_analysis AS p WHERE p.analysis_id = s.analysis_id
);

INSERT INTO lacz_tissues (tissue_code, tissue_name)
SELECT seed.tissue_code, seed.tissue_name
FROM (
    SELECT 'blood' AS tissue_code, 'Blood' AS tissue_name
    UNION ALL SELECT 'brain', 'Brain'
    UNION ALL SELECT 'colon', 'Colon'
    UNION ALL SELECT 'eye', 'Eye'
    UNION ALL SELECT 'heart', 'Heart'
    UNION ALL SELECT 'kidney', 'Kidney'
    UNION ALL SELECT 'liver', 'Liver'
    UNION ALL SELECT 'lung', 'Lung'
    UNION ALL SELECT 'skeletal_muscle', 'Skeletal muscle'
    UNION ALL SELECT 'skin', 'Skin'
    UNION ALL SELECT 'vascular_system', 'Vascular system'
) AS seed
WHERE NOT EXISTS (
    SELECT 1 FROM lacz_tissues AS d WHERE d.tissue_code = seed.tissue_code
);

-- Keep a row for every source tissue cell, including SQL NULL statuses.
INSERT INTO phenotype_lacz (analysis_id, tissue_code, lacz_status)
SELECT s.analysis_id, t.tissue_code,
       CASE t.tissue_code
           WHEN 'blood' THEN s.lacz_blood
           WHEN 'brain' THEN s.lacz_brain
           WHEN 'colon' THEN s.lacz_colon
           WHEN 'eye' THEN s.lacz_eye
           WHEN 'heart' THEN s.lacz_heart
           WHEN 'kidney' THEN s.lacz_kidney
           WHEN 'liver' THEN s.lacz_liver
           WHEN 'lung' THEN s.lacz_lung
           WHEN 'skeletal_muscle' THEN s.lacz_skeletal_muscle
           WHEN 'skin' THEN s.lacz_skin
           WHEN 'vascular_system' THEN s.lacz_vascular_system
       END
FROM stg_phenotype_analysis AS s
CROSS JOIN lacz_tissues AS t
WHERE NOT EXISTS (
    SELECT 1 FROM phenotype_lacz AS l
    WHERE l.analysis_id = s.analysis_id AND l.tissue_code = t.tissue_code
);
SELECT 'normalized_rows' AS checkpoint,
       27971 AS expected_phenotype_rows,
       (SELECT COUNT(*) FROM phenotype_analysis) AS actual_phenotype_rows,
       307681 AS expected_lacz_rows,
       (SELECT COUNT(*) FROM phenotype_lacz) AS actual_lacz_rows;

INSERT INTO stg_import_assertion (check_name, issues)
SELECT 'normalized_lacz_rows', ABS(COUNT(*) - 307681)
FROM phenotype_lacz;

INSERT INTO stg_import_assertion (check_name, issues)
SELECT 'normalized_phenotype_rows', ABS(COUNT(*) - 27971)
FROM phenotype_analysis;

-- Step 3. Derive pending cross-references and finish parameter grouping.
-- Candidate mappings require exactly one observed symbol and one mouse Ensembl ID.
-- Preserve existing review statuses when the same candidate is already present.
INSERT INTO mouse_gene_ensembl_candidates (
    mgi_mouse_gene_id, ensembl_gene_id, matched_symbol, match_method, review_status
)
SELECT c.mgi_mouse_gene_id, c.ensembl_gene_id, c.matched_symbol, 'unique_mouse_symbol_match', 'pending'
FROM (
    SELECT s.mgi_mouse_gene_id,
           MIN(g.ensembl_gene_id) AS ensembl_gene_id,
           MIN(s.mouse_gene_symbol) AS matched_symbol
    FROM (
        SELECT gene_accession_id AS mgi_mouse_gene_id, gene_symbol AS mouse_gene_symbol
        FROM phenotype_analysis
        UNION
        SELECT mgi_mouse_gene_id, mouse_gene_symbol
        FROM disease_information
    ) AS s
    LEFT JOIN homology_genes AS g
        ON s.mouse_gene_symbol = g.gene_name
       AND g.species = 'mouse'
    GROUP BY s.mgi_mouse_gene_id
    HAVING COUNT(DISTINCT s.mouse_gene_symbol) = 1
       AND COUNT(DISTINCT g.ensembl_gene_id) = 1
) AS c
WHERE NOT EXISTS (
    SELECT 1 FROM mouse_gene_ensembl_candidates AS d
    WHERE d.mgi_mouse_gene_id = c.mgi_mouse_gene_id AND d.ensembl_gene_id = c.ensembl_gene_id
);

INSERT INTO parameter_group_members (parameter_group_id, parameter_id)
SELECT DISTINCT g.parameter_group_id, p.parameter_id
FROM parameter_groups AS g
CROSS JOIN phenotype_analysis AS p
WHERE p.parameter_id IS NOT NULL
  AND (
      (
          g.group_name = 'Weight'
          AND (
              LOWER(TRIM(p.parameter_name)) IN ('weight', 'body weight', 'body mass')
              OR LOWER(TRIM(p.parameter_name)) LIKE 'body mass before %'
              OR LOWER(TRIM(p.parameter_name)) LIKE 'body mass after %'
          )
      )
      OR (
          g.group_name = 'Brain'
          AND LOWER(p.parameter_name) REGEXP
              'brain|cerebr|cerebell|hippocamp|hypothalam|thalam|striat|olfactory bulb|corpus callosum'
      )
      OR (
          g.group_name = 'Heart'
          AND LOWER(p.parameter_name) REGEXP 'heart|cardiac|aorta'
      )
      OR (
          g.group_name = 'Eye'
          AND LOWER(p.parameter_name) REGEXP
              '(^|[^a-z])(eye|eyes|eyelid|cornea|corneal|lens|retina|retinal|optic|pupil|iris)'
      )
      OR (
          g.group_name = 'Blood'
          AND LOWER(p.parameter_name) REGEXP
              'haematocrit|hematocrit|haemoglobin|hemoglobin|platelet|corpuscular|^(white|red)[ -]+blood[ -]+cell'
          AND p.parameter_id <> 'IMPC_CBC_052_001'
          AND LOWER(p.parameter_name) NOT REGEXP 'a1c|glycos|glycat'
      )
  )
  AND NOT EXISTS (
      SELECT 1
      FROM parameter_group_members AS m
      WHERE m.parameter_group_id = g.parameter_group_id
        AND m.parameter_id = p.parameter_id
  );
-- Final counts are checked before the only commit.
INSERT INTO stg_import_assertion (check_name, issues) VALUES
    ('final_disease_information', ABS((SELECT COUNT(*) FROM disease_information) - 13912)),
    ('final_disease_genotype_links', ABS((SELECT COUNT(*) FROM disease_genotype_links) - 7339)),
    ('final_diseases', ABS((SELECT COUNT(*) FROM diseases) - 5727)),
    ('final_parameter_descriptions', ABS((SELECT COUNT(*) FROM impc_parameter_description) - 5311)),
    ('final_procedures', ABS((SELECT COUNT(*) FROM impc_procedure) - 5311)),
    ('final_homology_genes', ABS((SELECT COUNT(*) FROM homology_genes) - 59792)),
    ('final_homology_relationships', ABS((SELECT COUNT(*) FROM homology_relationships) - 50663)),
    ('final_mouse_genes', ABS((SELECT COUNT(*) FROM mouse_genes) - 6905)),
    ('final_phenotype_parameters', ABS((SELECT COUNT(*) FROM phenotype_parameters) - 4626)),
    ('final_mouse_alleles', ABS((SELECT COUNT(*) FROM mouse_alleles) - 2869)),
    ('final_lacz_tissues', ABS((SELECT COUNT(*) FROM lacz_tissues) - 11)),
    ('final_parameter_groups', ABS((SELECT COUNT(*) FROM parameter_groups) - 6)),
    ('final_group_members', ABS((SELECT COUNT(*) FROM parameter_group_members) - 479)),
    ('final_mappings', ABS((SELECT COUNT(*) FROM mouse_gene_ensembl_candidates) - 6742));

-- Check analysis fields and all eleven LacZ statuses against the main snapshot.
INSERT INTO stg_import_assertion (check_name, issues)
SELECT 'missing_analysis_id' AS check_name, COUNT(*) AS issue_count
FROM stg_phenotype_analysis AS s
LEFT JOIN phenotype_analysis AS p USING (analysis_id)
WHERE p.analysis_id IS NULL
UNION ALL
SELECT 'extra_analysis_id', COUNT(*)
FROM phenotype_analysis AS p
LEFT JOIN stg_phenotype_analysis AS s USING (analysis_id)
WHERE s.analysis_id IS NULL
UNION ALL
SELECT 'analysis_fields_differ', COUNT(*)
FROM stg_phenotype_analysis AS s
JOIN phenotype_analysis AS p USING (analysis_id)
WHERE NOT (
    CAST(JSON_ARRAY(s.analysis_id, s.gene_accession_id, s.gene_symbol, s.allele_symbol,
         s.strain_name, s.parameter_id, s.parameter_name, s.mouse_life_stage,
         s.source_file) AS BINARY)
    <=>
    CAST(JSON_ARRAY(p.analysis_id, p.gene_accession_id, p.gene_symbol, p.allele_symbol,
         p.strain_name, p.parameter_id, p.parameter_name, p.mouse_life_stage,
         p.source_file) AS BINARY)
) OR NOT (s.pvalue <=> p.pvalue)
UNION ALL
SELECT 'allele_gene_pair_not_found', COUNT(*)
FROM phenotype_analysis AS p
LEFT JOIN mouse_alleles AS a
  ON a.mgi_mouse_gene_id = p.gene_accession_id AND a.allele_symbol = p.allele_symbol
WHERE p.allele_symbol IS NOT NULL AND a.mgi_mouse_gene_id IS NULL;

-- Use the fixed input columns to define the expected tissue set.
INSERT INTO stg_import_assertion (check_name, issues)
WITH expected_lacz AS (
    SELECT s.analysis_id, j.tissue_code,
           CASE j.tissue_code
               WHEN 'blood' THEN s.lacz_blood
               WHEN 'brain' THEN s.lacz_brain
               WHEN 'colon' THEN s.lacz_colon
               WHEN 'eye' THEN s.lacz_eye
               WHEN 'heart' THEN s.lacz_heart
               WHEN 'kidney' THEN s.lacz_kidney
               WHEN 'liver' THEN s.lacz_liver
               WHEN 'lung' THEN s.lacz_lung
               WHEN 'skeletal_muscle' THEN s.lacz_skeletal_muscle
               WHEN 'skin' THEN s.lacz_skin
               WHEN 'vascular_system' THEN s.lacz_vascular_system
           END AS expected_status
    FROM stg_phenotype_analysis AS s
    CROSS JOIN JSON_TABLE(
        '["blood","brain","colon","eye","heart","kidney","liver","lung","skeletal_muscle","skin","vascular_system"]',
        '$[*]' COLUMNS (tissue_code VARCHAR(24) PATH '$')
    ) AS j
)
SELECT 'lacz_cells_match_main_snapshot',
       SUM(l.analysis_id IS NULL OR NOT (
           CAST(e.expected_status AS BINARY) <=> CAST(l.lacz_status AS BINARY)
       ))
       + (SELECT COUNT(*) FROM phenotype_lacz) - COUNT(l.analysis_id)
FROM expected_lacz AS e
LEFT JOIN phenotype_lacz AS l
  ON l.analysis_id = e.analysis_id
 AND l.tissue_code = e.tissue_code COLLATE utf8mb4_unicode_ci;

COMMIT;
SELECT 'GROUP9_IMPORT_VERIFIED' AS outcome,
       DATABASE() AS target_schema,
       (SELECT COUNT(*) FROM disease_information) AS disease_info_rows,
       (SELECT COUNT(*) FROM homology_genes) AS homology_gene_rows,
       (SELECT COUNT(*) FROM homology_relationships) AS homology_relationship_rows,
       (SELECT COUNT(*) FROM phenotype_analysis) AS phenotype_rows,
       (SELECT COUNT(*) FROM phenotype_lacz) AS lacz_rows,
       (SELECT COUNT(*) FROM lacz_tissues) AS tissue_count,
       (SELECT COUNT(*) FROM parameter_groups) AS parameter_group_count,
       (SELECT COUNT(*) FROM mouse_gene_ensembl_candidates WHERE review_status = 'pending')
           AS pending_candidates,
       (SELECT COUNT(*) FROM parameter_group_members) AS parameter_group_members,
       (SELECT COALESCE(SUM(warnings), 0) FROM stg_import_diagnostics
        WHERE expected_rows > 0) AS supporting_csv_warnings;
SELECT tissue_code, COUNT(*) AS tissue_rows,
       COUNT(*) - COUNT(lacz_status) AS null_status_rows,
       COUNT(lacz_status) AS non_null_status_rows
FROM phenotype_lacz
GROUP BY tissue_code
ORDER BY tissue_code;

DROP TEMPORARY TABLE
    stg_disease_information,
    stg_disease_genotype_links,
    stg_impc_parameter_description,
    stg_impc_procedure,
    stg_homology_genes,
    stg_homology_relationships,
    stg_import_assertion,
    stg_import_diagnostics;
-- Run 04_validate_data.sql to verify the completed import.

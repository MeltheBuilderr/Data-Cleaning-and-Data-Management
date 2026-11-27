-- Group 9 database import
-- Run scripts 01 and 02 before this file.
-- Execute each numbered step separately. Stop if a statement fails.
-- The six LOAD DATA LOCAL INFILE statements require local file loading
-- to be enabled on the MySQL server and in the client connection.

-- Step 1. Run on an empty database after creating the tables and indexes.
USE impc_mouse_phenotype_repro_test;

ROLLBACK;

DROP TEMPORARY TABLE IF EXISTS
    stg_disease_information,
    stg_disease_genotype_links,
    stg_impc_parameter_description;

SET SESSION time_zone = '+00:00';

SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE TEMPORARY TABLE stg_disease_information LIKE disease_information;

CREATE TEMPORARY TABLE stg_disease_genotype_links LIKE disease_genotype_links;

CREATE TEMPORARY TABLE stg_impc_parameter_description LIKE impc_parameter_description;

START TRANSACTION;

LOAD DATA LOCAL INFILE 'E:/Studyyiyi/4people/final_data/IMPC_parameter_description.csv'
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

LOAD DATA LOCAL INFILE 'E:/Studyyiyi/4people/final_data/Disease_information.csv'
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

LOAD DATA LOCAL INFILE 'E:/Studyyiyi/4people/final_data/disease_genotype_links.csv'
INTO TABLE stg_disease_genotype_links
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(@doid, @mouse_genotype_id)
SET doid = NULLIF(TRIM(@doid), ''),
    mouse_genotype_id = NULLIF(TRIM(TRAILING '\r' FROM TRIM(@mouse_genotype_id)), '');

INSERT INTO mouse_genes (mgi_mouse_gene_id)
SELECT DISTINCT mgi_mouse_gene_id FROM stg_disease_information;

INSERT INTO diseases (doid)
SELECT doid FROM stg_disease_information
UNION
SELECT doid FROM stg_disease_genotype_links;

INSERT INTO phenotype_parameters (parameter_id)
SELECT DISTINCT parameter_id FROM stg_impc_parameter_description;

INSERT INTO impc_parameter_description (
    impc_parameter_orig_id, parameter_name, parameter_description, parameter_id
)
SELECT impc_parameter_orig_id, parameter_name, parameter_description, parameter_id
FROM stg_impc_parameter_description;

INSERT INTO disease_information (
    human_gene_symbol, human_gene_name, hgnc_id, disease_ontology_term,
    doid, mouse_genotype_ids_raw, mouse_gene_symbol, mgi_mouse_gene_id
)
SELECT human_gene_symbol, human_gene_name, hgnc_id, disease_ontology_term,
       doid, mouse_genotype_ids_raw, mouse_gene_symbol, mgi_mouse_gene_id
FROM stg_disease_information
ORDER BY disease_information_id;

INSERT INTO disease_genotype_links (doid, mouse_genotype_id)
SELECT doid, mouse_genotype_id
FROM stg_disease_genotype_links;

LOAD DATA LOCAL INFILE 'E:/Studyyiyi/4people/final_data/IMPC_procedure.csv'
INTO TABLE impc_procedure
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

LOAD DATA LOCAL INFILE 'E:/Studyyiyi/4people/final_data/bespoke_homology_genes.csv'
INTO TABLE homology_genes
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(@ensembl_gene_id, @species, @gene_name)
SET ensembl_gene_id = NULLIF(TRIM(@ensembl_gene_id), ''),
    species = NULLIF(TRIM(@species), ''),
    gene_name = NULLIF(NULLIF(TRIM(TRAILING '\r' FROM TRIM(@gene_name)), ''), 'NA');

LOAD DATA LOCAL INFILE 'E:/Studyyiyi/4people/final_data/bespoke_homology_relationships.csv'
INTO TABLE homology_relationships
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

INSERT INTO parameter_groups (group_name, group_description)
VALUES
    ('Weight', 'Body weight measurements'),
    ('Images', 'Imaging-related parameters'),
    ('Brain', 'Brain and brain-region parameters, including LacZ expression, development, morphology and pathology'),
    ('Heart', 'Cardiac measurements'),
    ('Blood', 'Haematology: blood cell counts, differential counts, haemoglobin and red cell and platelet indices'),
    ('Eye', 'Eye and optic nerve-related expression, development, morphology, pathology, ophthalmic measurements and images');

INSERT INTO parameter_group_members (parameter_group_id, parameter_id)
SELECT DISTINCT g.parameter_group_id, d.parameter_id
FROM parameter_groups AS g
CROSS JOIN impc_parameter_description AS d
WHERE (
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
);

COMMIT;

DROP TEMPORARY TABLE
    stg_disease_information,
    stg_disease_genotype_links,
    stg_impc_parameter_description;

-- Step 2. Import files_clean_FINAL_cleaned.csv manually in DBeaver.
-- Before importing, compare the CSV's gene_accession_id and parameter_id
-- values with the two parent tables. Prepare distinct lists of missing IDs
-- and import them into mouse_genes(mgi_mouse_gene_id) and
-- phenotype_parameters(parameter_id). Exclude blank and NA parameter IDs.
-- Then import the original CSV into the existing phenotype_analysis table.
-- Use UTF-8, comma separator, first-row headers and double-quote quoting.
-- Map columns by name and convert NA and empty fields to SQL NULL.
-- Keep foreign-key checks enabled. Verify 27971 rows before Step 3.

-- Step 3. Run after the manual phenotype_analysis import has been committed.
USE impc_mouse_phenotype_repro_test;

DROP TEMPORARY TABLE IF EXISTS stg_recomputed_candidates;
CREATE TEMPORARY TABLE stg_recomputed_candidates
LIKE mouse_gene_ensembl_candidates;

INSERT INTO stg_recomputed_candidates (
    mgi_mouse_gene_id, ensembl_gene_id, matched_symbol, match_method, review_status
)
SELECT s.mgi_mouse_gene_id,
       MIN(g.ensembl_gene_id),
       MIN(s.mouse_gene_symbol),
       'unique_mouse_symbol_match',
       'pending'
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
   AND COUNT(DISTINCT g.ensembl_gene_id) = 1;

SELECT COUNT(*) INTO @recomputed_count
FROM stg_recomputed_candidates;

START TRANSACTION;

DELETE c
FROM mouse_gene_ensembl_candidates AS c
LEFT JOIN stg_recomputed_candidates AS s
    ON s.mgi_mouse_gene_id = c.mgi_mouse_gene_id
   AND s.ensembl_gene_id = c.ensembl_gene_id
WHERE @recomputed_count = 6742
  AND c.review_status = 'pending'
  AND s.mgi_mouse_gene_id IS NULL;

INSERT INTO mouse_gene_ensembl_candidates (
    mgi_mouse_gene_id, ensembl_gene_id, matched_symbol, match_method, review_status
)
SELECT s.mgi_mouse_gene_id, s.ensembl_gene_id,
       s.matched_symbol, s.match_method, s.review_status
FROM stg_recomputed_candidates AS s
LEFT JOIN mouse_gene_ensembl_candidates AS c
    ON c.mgi_mouse_gene_id = s.mgi_mouse_gene_id
   AND c.ensembl_gene_id = s.ensembl_gene_id
WHERE @recomputed_count = 6742
  AND c.mgi_mouse_gene_id IS NULL;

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

COMMIT;

SELECT @recomputed_count AS recomputed_candidates,
       COUNT(*) AS total_candidates,
       COUNT(CASE WHEN review_status = 'pending' THEN 1 END) AS pending_candidates,
       COUNT(DISTINCT mgi_mouse_gene_id) AS distinct_mgi_ids
FROM mouse_gene_ensembl_candidates;

DROP TEMPORARY TABLE stg_recomputed_candidates;

-- Run 04_validate_data.sql to verify the completed import.
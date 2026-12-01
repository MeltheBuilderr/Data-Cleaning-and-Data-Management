-- Build in a new schema. If CREATE DATABASE reports that it already exists,
-- stop and choose a fresh name consistently across scripts 01-05.
CREATE DATABASE impc_mouse_phenotype_restore3
    CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

USE impc_mouse_phenotype_restore3;

CREATE TABLE IF NOT EXISTS mouse_genes (
    mgi_mouse_gene_id VARCHAR(20) NOT NULL,
    PRIMARY KEY (mgi_mouse_gene_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE mouse_alleles (
    mgi_mouse_gene_id VARCHAR(20) NOT NULL,
    allele_symbol VARCHAR(128) NOT NULL,
    PRIMARY KEY (mgi_mouse_gene_id, allele_symbol),
    CONSTRAINT fk_allele_mouse_gene FOREIGN KEY (mgi_mouse_gene_id)
        REFERENCES mouse_genes (mgi_mouse_gene_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE lacz_tissues (
    tissue_code VARCHAR(24) PRIMARY KEY,
    tissue_name VARCHAR(64) NOT NULL UNIQUE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS diseases (
    doid VARCHAR(20) NOT NULL,
    PRIMARY KEY (doid)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS phenotype_parameters (
    parameter_id VARCHAR(64) NOT NULL,
    PRIMARY KEY (parameter_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS homology_genes (
    ensembl_gene_id VARCHAR(32) NOT NULL,
    species VARCHAR(32) NOT NULL,
    gene_name VARCHAR(64) NULL,
    PRIMARY KEY (ensembl_gene_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS parameter_groups (
    parameter_group_id SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
    group_name VARCHAR(100) NOT NULL,
    group_description TEXT NULL,
    PRIMARY KEY (parameter_group_id),
    UNIQUE KEY uq_parameter_group_name (group_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

USE impc_mouse_phenotype_restore3;

CREATE TABLE IF NOT EXISTS phenotype_parameters (
    parameter_id VARCHAR(64) NOT NULL,
    PRIMARY KEY (parameter_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

SHOW TABLES;

CREATE TABLE IF NOT EXISTS phenotype_analysis (
    analysis_id VARCHAR(32) NOT NULL,
    gene_accession_id VARCHAR(20) NOT NULL,
    gene_symbol VARCHAR(32) NOT NULL,
    allele_symbol VARCHAR(128) NULL,
    strain_name VARCHAR(100) NOT NULL,
    parameter_id VARCHAR(64) NULL,
    pvalue DOUBLE NULL,
    parameter_name VARCHAR(255) NOT NULL,
    mouse_life_stage VARCHAR(64) NULL,
    source_file VARCHAR(255) NOT NULL,
    PRIMARY KEY (analysis_id),
    UNIQUE KEY uq_phenotype_analysis_source_file (source_file),
    CONSTRAINT fk_phenotype_mouse_gene
        FOREIGN KEY (gene_accession_id)
        REFERENCES mouse_genes (mgi_mouse_gene_id),
    CONSTRAINT fk_phenotype_parameter
        FOREIGN KEY (parameter_id)
        REFERENCES phenotype_parameters (parameter_id),
    CONSTRAINT fk_phenotype_gene_allele
        FOREIGN KEY (gene_accession_id, allele_symbol)
        REFERENCES mouse_alleles (mgi_mouse_gene_id, allele_symbol),
    CONSTRAINT chk_phenotype_pvalue CHECK (pvalue BETWEEN 0 AND 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE phenotype_lacz (
    analysis_id VARCHAR(32) NOT NULL,
    tissue_code VARCHAR(24) NOT NULL,
    lacz_status VARCHAR(32) NULL,
    PRIMARY KEY (analysis_id, tissue_code),
    CONSTRAINT fk_lacz_analysis FOREIGN KEY (analysis_id)
        REFERENCES phenotype_analysis (analysis_id),
    CONSTRAINT fk_lacz_tissue FOREIGN KEY (tissue_code)
        REFERENCES lacz_tissues (tissue_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Persistent parsed CSV snapshot. LIKE preserves types and CHECK but omits FKs.
CREATE TABLE stg_phenotype_analysis LIKE phenotype_analysis;

ALTER TABLE stg_phenotype_analysis
    ADD COLUMN lacz_blood VARCHAR(32) NULL,
    ADD COLUMN lacz_brain VARCHAR(32) NULL,
    ADD COLUMN lacz_colon VARCHAR(32) NULL,
    ADD COLUMN lacz_eye VARCHAR(32) NULL,
    ADD COLUMN lacz_heart VARCHAR(32) NULL,
    ADD COLUMN lacz_kidney VARCHAR(32) NULL,
    ADD COLUMN lacz_liver VARCHAR(32) NULL,
    ADD COLUMN lacz_lung VARCHAR(32) NULL,
    ADD COLUMN lacz_skeletal_muscle VARCHAR(32) NULL,
    ADD COLUMN lacz_skin VARCHAR(32) NULL,
    ADD COLUMN lacz_vascular_system VARCHAR(32) NULL;

CREATE TABLE IF NOT EXISTS disease_information (
    disease_information_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    human_gene_symbol VARCHAR(32) NOT NULL,
    human_gene_name VARCHAR(255) NOT NULL,
    hgnc_id VARCHAR(20) NOT NULL,
    disease_ontology_term VARCHAR(255) NOT NULL,
    doid VARCHAR(20) NOT NULL,
    mouse_genotype_ids_raw TEXT NULL,
    mouse_gene_symbol VARCHAR(32) NOT NULL,
    mgi_mouse_gene_id VARCHAR(20) NOT NULL,
    PRIMARY KEY (disease_information_id),
    UNIQUE KEY uq_gene_disease_association (hgnc_id, doid, mgi_mouse_gene_id),
    CONSTRAINT fk_disease_information_disease
        FOREIGN KEY (doid)
        REFERENCES diseases (doid),
    CONSTRAINT fk_disease_mouse_gene
        FOREIGN KEY (mgi_mouse_gene_id)
        REFERENCES mouse_genes (mgi_mouse_gene_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS disease_genotype_links (
    doid VARCHAR(20) NOT NULL,
    mouse_genotype_id VARCHAR(20) NOT NULL,
    PRIMARY KEY (doid, mouse_genotype_id),
    CONSTRAINT fk_genotype_links_disease
        FOREIGN KEY (doid)
        REFERENCES diseases (doid)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS impc_parameter_description (
    impc_parameter_orig_id INT UNSIGNED NOT NULL,
    parameter_name VARCHAR(255) NOT NULL,
    parameter_description TEXT NULL,
    parameter_id VARCHAR(64) NOT NULL,
    PRIMARY KEY (impc_parameter_orig_id),
    CONSTRAINT fk_parameter_description_parameter
        FOREIGN KEY (parameter_id)
        REFERENCES phenotype_parameters (parameter_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS impc_procedure (
    impc_parameter_orig_id INT UNSIGNED NOT NULL,
    procedure_name VARCHAR(255) NOT NULL,
    procedure_description TEXT NULL,
    is_mandatory BOOLEAN NOT NULL,
    PRIMARY KEY (impc_parameter_orig_id),
    CONSTRAINT fk_procedure_parameter_version
        FOREIGN KEY (impc_parameter_orig_id)
        REFERENCES impc_parameter_description (impc_parameter_orig_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS homology_relationships (
    query_gene_id VARCHAR(32) NOT NULL,
    query_species VARCHAR(32) NOT NULL,
    target_gene_id VARCHAR(32) NOT NULL,
    target_species VARCHAR(32) NOT NULL,
    last_common_ancestor VARCHAR(100) NOT NULL,
    homology_type VARCHAR(64) NOT NULL,
    target_identity_percent DECIMAL(7,4) NOT NULL,
    source_file VARCHAR(255) NOT NULL,
    PRIMARY KEY (
        query_gene_id,
        query_species,
        target_gene_id,
        target_species,
        homology_type
    ),
    CONSTRAINT fk_homology_query_gene
        FOREIGN KEY (query_gene_id)
        REFERENCES homology_genes (ensembl_gene_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_homology_target_gene
        FOREIGN KEY (target_gene_id)
        REFERENCES homology_genes (ensembl_gene_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_target_identity_percent
        CHECK (target_identity_percent BETWEEN 0 AND 100)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS mouse_gene_ensembl_candidates (
    mgi_mouse_gene_id VARCHAR(20) NOT NULL,
    ensembl_gene_id VARCHAR(32) NOT NULL,
    matched_symbol VARCHAR(64) NOT NULL,
    match_method VARCHAR(64) NOT NULL,
    review_status VARCHAR(32) NOT NULL,
    PRIMARY KEY (mgi_mouse_gene_id, ensembl_gene_id),
    CONSTRAINT fk_candidate_mouse_gene
        FOREIGN KEY (mgi_mouse_gene_id)
        REFERENCES mouse_genes (mgi_mouse_gene_id),
    CONSTRAINT fk_candidate_ensembl_gene
        FOREIGN KEY (ensembl_gene_id)
        REFERENCES homology_genes (ensembl_gene_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS parameter_group_members (
    parameter_group_id SMALLINT UNSIGNED NOT NULL,
    parameter_id VARCHAR(64) NOT NULL,
    PRIMARY KEY (parameter_group_id, parameter_id),
    CONSTRAINT fk_parameter_group_member_group
        FOREIGN KEY (parameter_group_id)
        REFERENCES parameter_groups (parameter_group_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT fk_group_members_parameter
        FOREIGN KEY (parameter_id)
        REFERENCES phenotype_parameters (parameter_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

SELECT COUNT(*) AS table_count
FROM information_schema.tables
WHERE table_schema = DATABASE()
  AND table_type = 'BASE TABLE';
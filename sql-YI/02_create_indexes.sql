-- Run once after 01. The final SELECT should report 18 named indexes.
USE impc_mouse_phenotype_restore3;

CREATE INDEX idx_lacz_tissue_status
    ON phenotype_lacz (tissue_code, lacz_status);

CREATE INDEX idx_phenotype_gene_accession
    ON phenotype_analysis (gene_accession_id);

CREATE INDEX idx_phenotype_gene_symbol
    ON phenotype_analysis (gene_symbol);

CREATE INDEX idx_phenotype_parameter_id
    ON phenotype_analysis (parameter_id);

CREATE INDEX idx_phenotype_parameter_name
    ON phenotype_analysis (parameter_name);

CREATE INDEX idx_phenotype_pvalue
    ON phenotype_analysis (pvalue);

CREATE INDEX idx_disease_information_doid
    ON disease_information (doid);

CREATE INDEX idx_disease_information_hgnc
    ON disease_information (hgnc_id);

CREATE INDEX idx_disease_information_mgi_gene
    ON disease_information (mgi_mouse_gene_id);

CREATE INDEX idx_disease_genotype_mouse_id
    ON disease_genotype_links (mouse_genotype_id);

CREATE INDEX idx_impc_parameter_id
    ON impc_parameter_description (parameter_id);

CREATE INDEX idx_impc_parameter_name
    ON impc_parameter_description (parameter_name);

CREATE INDEX idx_impc_procedure_name
    ON impc_procedure (procedure_name);

CREATE INDEX idx_homology_genes_species
    ON homology_genes (species);

CREATE INDEX idx_homology_genes_name
    ON homology_genes (gene_name);

CREATE INDEX idx_homology_target_gene
    ON homology_relationships (target_gene_id);

CREATE INDEX idx_homology_type
    ON homology_relationships (homology_type);

CREATE INDEX idx_parameter_group_member_parameter
    ON parameter_group_members (parameter_id);

SELECT COUNT(*) AS named_index_count
FROM information_schema.statistics
WHERE table_schema = DATABASE()
  AND LEFT(index_name, 4) = 'idx_'
  AND seq_in_index = 1;
# Load functions
library(dplyr)
library(stringr)

data_path <- "group9_data"
# unzip group9 raw data first
basepath <- list.files(path = data_path,pattern = "\\.csv$",full.names = TRUE,recursive = TRUE,ignore.case = TRUE)

# Correct data entry from sop
correct_lacz = c("No data", "ambiguous", "expression", "imageOnly", "no expression", "tissue not available")
correct_strain_name = c("B6Brd;B6Dnk;B6N-Tyr<c-Brd>", "C57BL/6Brd-Tyr<c-Brd>", "C57BL/6Dnk", "C57BL/6JTyr;C57BL/6N", "C57BL/6N", "C57BL/6NCrl", "C57BL/6NJ", "C57BL/6NTac", "C57BL/6NTacDen")
correct_mouse_life_stage = c("E12.5", "E15.5", "E18.5","E9.5","Early adult","Late adult","Middle aged adult")

# CAPLOCKS gene symbols
exclude <- c("BC048562", "C3", "C9", "F7", "F10", "F2", "H2M5", "H2Q10", "AU021092", "AI837181", "AB124611", "4933427D14RIK")

# Merge all raw data
all.rows <- list()
for (i in seq_along(basepath)) {
  d <- read.csv(basepath[i], header = FALSE, colClasses = "character", quote = "")
  d[] <- lapply(d, function(col) gsub('"', "", col))
  row <- as.data.frame(t(d[, 2]))
  colnames(row) <- d[, 1]
  row$source_file <- basename(basepath[i])
  all.rows[[i]] <- row
}

files0 <- dplyr::bind_rows(all.rows)
dim(files0)                
names(files0)             
colSums(is.na(files0))      

# Find which column is not NA in misspelled row
which(!is.na(files0$`laczColonno expression`))
which(!is.na(files0$parameterName))
which(!is.na(files0$`strain_nameC57BL/6NJ`))
which(!is.na(files0$`parameter_stable_id	IMPC_EYE_016_001`))

# Duplicate a new copy of the raw data table to clean the dataset
files_clean <- files0
head(files_clean)

# Combine data and keep overlapping NAs
files_clean$parameter_name = coalesce(files_clean$parameter_name, files_clean$parameterName)

# Check analysis id
unique(files_clean$analysis_id)
table(nchar(files_clean$analysis_id))
sum(duplicated(files_clean$analysis_id)) 
sum(files_clean$analysis_id == "", na.rm = TRUE)      
sum(is.na(files_clean$analysis_id))         
files_clean$analysis_id[nchar(files_clean$analysis_id) != 12]

# Find the analysis_id value thats empty and replace it with its analysis id
which(files_clean$analysis_id == "")
sum(files_clean$analysis_id == "", na.rm = TRUE)

# Replace value
files_clean$strain_name[files_clean$source_file == "an7448120692.csv"] <- "C57BL/6NJ" 
files_clean$parameter_stable_id[files_clean$source_file == "an7517835961.csv"] <- "IMPC_EYE_016_001"
files_clean$lacz_colon[files_clean$source_file == "an6361581748.csv"] <- "no expression"
files_clean$analysis_id[files_clean$source_file == "an6601057862.csv"] <- "an6601057862"

# Remove duplicated columns and check final column numbers
files_clean <- files_clean %>% 
  select(-`laczColonno expression`, -`parameterName`, -`strain_nameC57BL/6NJ`, -`parameter_stable_id	IMPC_EYE_016_001`)

# Check and change data type 
str(files_clean)
files_clean$p_value <- as.numeric(files_clean$p_value)
str(files_clean$p_value)

# Create a function to check allowed category 
flag_values <- function(data, variable, allowed){
  col   <- data[[variable]]
  valid <- col %in% allowed | is.na(col)
  flagged <- unique(col[!valid])
  table(flagged)
}
#mouse_life_stage
flag_values(
  files_clean,
  variable = "mouse_life_stage",
  correct_mouse_life_stage)
#strain_name
flag_values(
  files_clean,
  variable = "strain_name",
  correct_strain_name)
#lacz_blood
flag_values(
  files_clean,
  variable = "lacz_blood",
  correct_lacz)
#lacz_brain
flag_values(
  files_clean,
  variable = "lacz_brain",
  correct_lacz)
#lacz_colon
flag_values(
  files_clean,
  variable = "lacz_colon",
  correct_lacz)
#lacz_eye
flag_values(
  files_clean,
  variable = "lacz_eye",
  correct_lacz)
#lacz_heart
flag_values(
  files_clean,
  variable = "lacz_heart",
  correct_lacz)
#lacz_kidney
flag_values(
  files_clean,
  variable = "lacz_kidney",
  correct_lacz)
#lacz_liver
flag_values(
  files_clean,
  variable = "lacz_liver",
  correct_lacz)
#lacz_lung
flag_values(
  files_clean,
  variable = "lacz_lung",
  correct_lacz)
#lacz_skeletal_muscle
flag_values(
  files_clean,
  variable = "lacz_skeletal_muscle",
  correct_lacz)
#lacz_skin
flag_values(
  files_clean,
  variable = "lacz_skin",
  correct_lacz)
#lacz_vascular_system
flag_values(
  files_clean,
  variable = "lacz_vascular_system",
  correct_lacz)

# Create a function for fixing misspelled words
fix_values <- function(x, valid, pattern) {
  valid_values     <- tolower(gsub(pattern, "", x))       
  corrected_target <- tolower(gsub(pattern, "", valid))
  hit <- match(valid_values, corrected_target)
  ifelse(is.na(hit), x, valid[hit])
}

files_clean<- files_clean %>%
  mutate(
    across(starts_with("lacz_"), ~ fix_values(.x, correct_lacz, "[^A-Za-z]")),
    mouse_life_stage = fix_values(mouse_life_stage, correct_mouse_life_stage, "[^A-Za-z0-9]"),
    strain_name = fix_values(strain_name, correct_strain_name, "[^A-Za-z0-9;<>/ -]"))

flag_values(files_clean, "lacz_brain", correct_lacz)
flag_values(files_clean, "mouse_life_stage", correct_mouse_life_stage)
flag_values(files_clean, "strain_name", correct_strain_name)

# Check if function accidentally created new NA values
sum(is.na(files0$lacz_blood)) #264
sum(is.na(files_clean$lacz_blood)) #264
sum(is.na(files0$lacz_brain)) #243
sum(is.na(files_clean$lacz_brain)) #243
sum(is.na(files0$lacz_colon)) #301
sum(is.na(files_clean$lacz_colon)) #300
sum(is.na(files0$lacz_eye)) #251
sum(is.na(files_clean$lacz_eye)) #251
sum(is.na(files0$lacz_heart)) #279 
sum(is.na(files_clean$lacz_heart)) #279
sum(is.na(files0$lacz_kidney)) #293
sum(is.na(files_clean$lacz_kidney)) #293
sum(is.na(files0$lacz_liver)) #283
sum(is.na(files_clean$lacz_liver)) #283
sum(is.na(files0$lacz_lung)) #284
sum(is.na(files_clean$lacz_lung)) #284
sum(is.na(files0$lacz_skeletal_muscle)) #293
sum(is.na(files_clean$lacz_skeletal_muscle)) #293
sum(is.na(files0$lacz_skin)) #286
sum(is.na(files_clean$lacz_skin)) #286
sum(is.na(files0$lacz_vascular_system)) #309
sum(is.na(files_clean$lacz_vascular_system)) #309
sum(is.na(files0$strain_name)) #1
sum(is.na(files_clean$strain_name)) #0
sum(is.na(files0$mouse_life_stage)) #271
sum(is.na(files_clean$mouse_life_stage)) #271
sum(is.na(files0$parameter_stable_id)) #278
sum(is.na(files_clean$parameter_stable_id)) #277
sum(is.na(files0$allele_symbol)) #293
sum(is.na(files_clean$allele_symbol)) #293
sum(is.na(files0$parameter_name)) #1
sum(is.na(files_clean$parameter_name)) #0
sum(is.na(files0$gene_symbol)) #255
sum(is.na(files_clean$gene_symbol)) #255
sum(is.na(files0$p_value)) #338
sum(is.na(files_clean$p_value)) #338
sum(is.na(files0$analysis_id)) #0
sum(is.na(files_clean$analysis_id)) #0
sum(is.na(files0$gene_accession_id)) #0
sum(is.na(files_clean$gene_accession_id)) #0

# Check p value
summary(files_clean$p_value)
sum(files_clean$p_value > 1, na.rm = TRUE) 
sum(files_clean$p_value < 0, na.rm = TRUE) 
which(files_clean$p_value < 0 | files_clean$p_value > 1)
# Change invalid p values to NA
files_clean[which(files_clean$p_value < 0 | files_clean$p_value > 1), 'p_value'] <- NA
# Double check p values 
which(files_clean$p_value < 0 | files_clean$p_value > 1)
summary(files_clean$p_value)

# Inspect parameter stable id
table(nchar(files0$parameter_stable_id), useNA = "ifany") 
table(nchar(files_clean$parameter_stable_id), useNA = "ifany") 

# Find the parameter id that exceeds 20 characters
files_clean$parameter_stable_id[which(nchar(files_clean$parameter_stable_id) == 21)]
# Strip punctuations off of parameter stable id
files_clean$parameter_stable_id <- gsub("[^A-Za-z0-9_]", "", files_clean$parameter_stable_id)

# Change typos in parameter id IMPC
unique(files_clean$parameter_stable_id[
  grepl("^IMP_C_", files_clean$parameter_stable_id)])
table(files_clean$parameter_stable_id[
  grepl("^IMP_C_", files_clean$parameter_stable_id)])

files_clean$parameter_stable_id <- sub(
  "^IMP_C_",
  "IMPC_",
  files_clean$parameter_stable_id)

# Check parameter stable id with double underscores
impc_double <- unique(files_clean$parameter_stable_id[
  grepl("^IMPC_.*__", files_clean$parameter_stable_id)
])
impc_double_fixed <- sub("__", "_", impc_double)

# Correct them back to single underscore
impc_double_to_fix <- impc_double[
  impc_double_fixed %in% files_clean$parameter_stable_id]

for (i in seq_along(impc_double_to_fix)) {
  files_clean$parameter_stable_id[
    files_clean$parameter_stable_id == impc_double_to_fix[i]
  ] <- sub("__", "_", impc_double_to_fix[i])}

# Double check
unique(files_clean$parameter_stable_id[
  grepl("^IMPC_.*__", files_clean$parameter_stable_id)])

# Check other IMPC errors
impc_errors <- unique(files_clean$parameter_stable_id[
  grepl("^IMPC_", files_clean$parameter_stable_id) &
    grepl("_[A-Z]_|_[0-9]_[0-9]", files_clean$parameter_stable_id)])
impc_errors #71 of them 
impc_letter_errors <- impc_errors[
  grepl("_[A-Z]_", impc_errors)]
impc_letter_errors #29 of them

impc_letter_fixed <- gsub(
  "_([A-Z])_",
  "\\1_",
  impc_letter_errors)

data.frame(
  original = impc_letter_errors,
  candidate = impc_letter_fixed,
  candidate_exists = impc_letter_fixed %in% files_clean$parameter_stable_id)

# Change it to IMPC_MUSTBEALPHABETSONLY_
impc_remainder <- sub("^IMPC_", "", impc_letter_errors)

data.frame(
  original = impc_letter_errors,
  remainder = impc_remainder)
impc_remainder_fixed <- gsub(
  "_",
  "",
  sub("_[0-9].*$", "", impc_remainder))
# Trial
impc_remainder_fixed[
  impc_letter_errors == "IMPC_CS_D_037_001"]

data.frame(
  original = impc_remainder,
  corrected = impc_remainder_fixed)
# Create a function to change 
for (i in seq_along(impc_letter_errors)) {
  {files_clean$parameter_stable_id[
      files_clean$parameter_stable_id == impc_letter_errors[i]
  ] <- paste0("IMPC_", impc_remainder_fixed[i])}
}
impc_errors_remaining <- unique(
  files_clean$parameter_stable_id[
    grepl("^IMPC_", files_clean$parameter_stable_id) &
      grepl("_[A-Z]_|_[0-9]_[0-9]", files_clean$parameter_stable_id)
  ])
unique(files_clean$parameter_stable_id[
  grepl("_[A-Z]_", files_clean$parameter_stable_id) &
    grepl("^IMPC_", files_clean$parameter_stable_id)])

# Remove underscore thats between numbers
#IMPC_EYE_
eye_errors <- impc_errors_remaining[
  grepl("^IMPC_EYE_", impc_errors_remaining)]

eye_candidates <- c("IMPC_EYE_067_001","IMPC_EYE_016_001","IMPC_EYE_027_001","IMPC_EYE_026_001",
                    "IMPC_EYE_013_001","IMPC_EYE_025_001", "IMPC_EYE_081_001", "IMPC_EYE_002_001")
data.frame(
  original = eye_errors,
  candidate = eye_candidates,
  exists = eye_candidates %in% files_clean$parameter_stable_id)

for (i in seq_along(eye_errors)) {
  files_clean$parameter_stable_id[
    files_clean$parameter_stable_id == eye_errors[i]
  ] <- eye_candidates[i]
}
unique(files_clean$parameter_stable_id[
  files_clean$parameter_stable_id %in% eye_errors])

#Non IMPC_EYE
impc_errors_others <- impc_errors_remaining[
  grepl("^IMPC_", impc_errors_remaining)
]
impc_errors_others

#IMPC_HEM
unique(files_clean$parameter_stable_id[
  grepl("^IMPC_HEM_", files_clean$parameter_stable_id)])
hem_errors <- impc_errors_others[
  grepl("^IMPC_HEM_", impc_errors_others)]

hem_candidates <- c(
  "IMPC_HEM_037_001",
  "IMPC_HEM_008_001",
  "IMPC_HEM_003_001",
  "IMPC_HEM_029_001",
  "IMPC_HEM_005_001")

data.frame(
  original = hem_errors,
  candidate = hem_candidates,
  exists = hem_candidates %in% files_clean$parameter_stable_id)
#Correct IMPC_HEM
for (i in seq_along(hem_errors)) {
  files_clean$parameter_stable_id[
    files_clean$parameter_stable_id == hem_errors[i]
  ] <- hem_candidates[i]
}
#IMPC_CBC
unique(files_clean$parameter_stable_id[
  grepl("^IMPC_CBC_", files_clean$parameter_stable_id)])

cbc_errors <- impc_errors_remaining[
  grepl("^IMPC_CBC_", impc_errors_remaining)
]

cbc_candidates <- c(
  "IMPC_CBC_012_001",
  "IMPC_CBC_015_001",
  "IMPC_CBC_006_001"
)

data.frame(
  original = cbc_errors,
  candidate = cbc_candidates,
  exists = cbc_candidates %in% files_clean$parameter_stable_id)
for (i in seq_along(cbc_errors)) {
  files_clean$parameter_stable_id[
    files_clean$parameter_stable_id == cbc_errors[i]
  ] <- cbc_candidates[i]
}
#IMPC_ECH
unique(files_clean$parameter_stable_id[
  grepl("^IMPC_ECH_", files_clean$parameter_stable_id)])

ech_errors <- impc_errors_remaining[
  grepl("^IMPC_ECH_", impc_errors_remaining)]

ech_candidates <- c(
  "IMPC_ECH_009_001",
  "IMPC_ECH_005_001",
  "IMPC_ECH_006_001")

data.frame(
  original = ech_errors,
  candidate = ech_candidates,
  exists = ech_candidates %in% files_clean$parameter_stable_id)
for (i in seq_along(ech_errors)) {
  files_clean$parameter_stable_id[
    files_clean$parameter_stable_id == ech_errors[i]
  ] <- ech_candidates[i]
}
#IMPC_HIS
his_errors <- c(
  "IMPC_HIS_147_0_02",
  "IMPC_HIS_087_0_01",
  "IMPC_HIS_133_0_01")
his_candidates <- c(
  "IMPC_HIS_147_002",
  "IMPC_HIS_087_001",
  "IMPC_HIS_133_001")
data.frame(
  original = his_errors,
  candidate = his_candidates,
  exists = his_candidates %in% files_clean$parameter_stable_id)
for (i in seq_along(his_errors)) {
  files_clean$parameter_stable_id[
    files_clean$parameter_stable_id == his_errors[i]
  ] <- his_candidates[i]
}
#IMPC_GRS
unique(files_clean$parameter_stable_id[
  grepl("^IMPC_GRS_", files_clean$parameter_stable_id)])
files_clean$parameter_stable_id[
  files_clean$parameter_stable_id == "IMPC_GRS_008_0_01"
] <- "IMPC_GRS_008_001"
#IMPC_DXA
unique(files_clean$parameter_stable_id[
  grepl("^IMPC_DXA_", files_clean$parameter_stable_id)])
dxa_errors <- c(
  "IMPC_DXA_0_04_001",
  "IMPC_DXA_005_0_01")
dxa_candidates <- c(
  "IMPC_DXA_004_001",
  "IMPC_DXA_005_001")
for (i in seq_along(dxa_errors)) {
  files_clean$parameter_stable_id[
    files_clean$parameter_stable_id == dxa_errors[i]
  ] <- dxa_candidates[i]
}
#IMPC_ECG
unique(files_clean$parameter_stable_id[
  grepl("^IMPC_ECG_", files_clean$parameter_stable_id)])
ecg_errors <- c(
  "IMPC_ECG_0_10_001",
  "IMPC_ECG_006_0_01")
ecg_candidates <- c(
  "IMPC_ECG_010_001",
  "IMPC_ECG_006_001")
for (i in seq_along(ecg_errors)) {
  files_clean$parameter_stable_id[
    files_clean$parameter_stable_id == ecg_errors[i]
  ] <- ecg_candidates[i]
}
#IMPC_CSD
unique(files_clean$parameter_stable_id[
  grepl("^IMPC_CSD_", files_clean$parameter_stable_id)])
csd_candidates <- c(
  "IMPC_CSD_051_002",
  "IMPC_CSD_028_001",
  "IMPC_CSD_042_002",
  "IMPC_CSD_007_001")
csd_candidates %in% files_clean$parameter_stable_id
csd_errors <- c(
  "IMPC_CSD_0_51_002",
  "IMPC_CSD_02_8_001",
  "IMPC_CSD_042_0_02",
  "IMPC_CSD_007_0_01")
for (i in seq_along(csd_errors)) {
  files_clean$parameter_stable_id[
    files_clean$parameter_stable_id == csd_errors[i]
  ] <- csd_candidates[i]
}
csd_errorss <- c(
  "IMPC_CSD_068_00_1",
  "IMPC_CSD_070_00_1")
csd_candidatess <- c(
  "IMPC_CSD_068_001",
  "IMPC_CSD_070_001")
for (i in seq_along(csd_errorss)) {
  files_clean$parameter_stable_id[
    files_clean$parameter_stable_id == csd_errorss[i]
  ] <- csd_candidatess[i]
}
#IMPC_XRY
unique(files_clean$parameter_stable_id[
  grepl("^IMPC_XRY_", files_clean$parameter_stable_id)])
xry_errors <- c(
  "IMPC_XRY_0_33_001",
  "IMPC_XRY_0_18_001",
  "IMPC_XRY_02_1_001",
  "IMPC_XRY_030_00_1")
xry_candidates <- c(
  "IMPC_XRY_033_001",
  "IMPC_XRY_018_001",
  "IMPC_XRY_021_001",
  "IMPC_XRY_030_001")
for (i in seq_along(xry_errors)) {
  files_clean$parameter_stable_id[
    files_clean$parameter_stable_id == xry_errors[i]
  ] <- xry_candidates[i]
}
#IMPC_VIA
unique(files_clean$parameter_stable_id[
  grepl("^IMPC_VIA_", files_clean$parameter_stable_id)])
files_clean$parameter_stable_id[
  files_clean$parameter_stable_id == "IMPC_VIA_0_66_001"
] <- "IMPC_VIA_066_001"
#IMPC_PAT
unique(files_clean$parameter_stable_id[
  grepl("^IMPC_PAT_", files_clean$parameter_stable_id)])
pat_errors <- c(
  "IMPC_PAT_02_3_002",
  "IMPC_PAT_007_0_02")
pat_candidates <- c(
  "IMPC_PAT_023_002",
  "IMPC_PAT_007_002")
for (i in seq_along(pat_errors)) {
  files_clean$parameter_stable_id[
    files_clean$parameter_stable_id == pat_errors[i]
  ] <- pat_candidates[i]
}
#IMPC_OFD
unique(files_clean$parameter_stable_id[
  grepl("^IMPC_OFD_", files_clean$parameter_stable_id)])
ofd_errors <- c(
  "IMPC_OFD_017_00_1",
  "IMPC_OFD_0_19_001")
ofd_candidates <- c(
  "IMPC_OFD_017_001",
  "IMPC_OFD_019_001")
for (i in seq_along(ofd_errors)) {
  files_clean$parameter_stable_id[
    files_clean$parameter_stable_id == ofd_errors[i]
  ] <- ofd_candidates[i]
}
#IMPC_ALZ
unique(files_clean$parameter_stable_id[
  grepl("^IMPC_ALZ_", files_clean$parameter_stable_id)])
alz_errors <- c(
  "IMPC_ALZ_06_9_001",
  "IMPC_ALZ_0_27_001",
  "IMPC_ALZ_102_00_1")
alz_candidates <- c(
  "IMPC_ALZ_069_001",
  "IMPC_ALZ_027_001",
  "IMPC_ALZ_102_001")
for (i in seq_along(alz_errors)) {
  files_clean$parameter_stable_id[
    files_clean$parameter_stable_id == alz_errors[i]
  ] <- alz_candidates[i]
}

#IMPC_ABR
unique(files_clean$parameter_stable_id[
  grepl("^IMPC_ABR_", files_clean$parameter_stable_id)])
files_clean$parameter_stable_id[
  files_clean$parameter_stable_id == "IMPC_ABR_008_0_01"
] <- "IMPC_ABR_008_001"

impc_errors_remaining <- unique(
  files_clean$parameter_stable_id[
    !is.na(files_clean$parameter_stable_id) &
      grepl("^IMPC_", files_clean$parameter_stable_id) &
      grepl("_[A-Z]_|_[0-9]_[0-9]", files_clean$parameter_stable_id)
  ]
)
# Check all IMPC_
impc_errors_remaining #"IMPC_FER_0_01_001"  "IMPC_CB_C__009_001"

# Extract the parts after ALPHABETS_
impc_numeric <- sub(
  "^IMPC_[A-Z]+_",
  "",
  impc_errors_remaining)

data.frame(
  original = impc_errors_remaining,
  numeric_part = impc_numeric)

files_clean$parameter_stable_id[
  files_clean$parameter_stable_id == "IMPC_FER_0_01_001"
] <- "IMPC_FER_001_001"
files_clean$parameter_stable_id[
  files_clean$parameter_stable_id == "IMPC_CB_C__009_001"
] <- "IMPC_CBC_009_001"
unique(files_clean$parameter_stable_id[
  grepl("^IMPC_", files_clean$parameter_stable_id) &
    grepl("__|_[A-Z]_", files_clean$parameter_stable_id)
])

# Remove double underscore
files_clean$parameter_stable_id <- gsub("IMPC__", "IMPC_", files_clean$parameter_stable_id)
files_clean$parameter_stable_id <- gsub("__", "_", files_clean$parameter_stable_id)
# Remove underscore at the begining of the parameter id
files_clean$parameter_stable_id <- gsub("^_", "", files_clean$parameter_stable_id)
# Fix lowercase parameter id
files_clean$parameter_stable_id <- toupper(files_clean$parameter_stable_id)
sum(grepl("[a-z]", files_clean$parameter_stable_id), na.rm = TRUE)

# Split prefixes
files_clean$parameter_stable_id <- gsub("^IM_PC_", "IMPC_", files_clean$parameter_stable_id)
files_clean$parameter_stable_id <- gsub("^I_MPC_", "IMPC_", files_clean$parameter_stable_id)
files_clean$parameter_stable_id <- gsub("^M_GP_", "MGP_", files_clean$parameter_stable_id)
files_clean$parameter_stable_id <- gsub("^E_SLIM_", "ESLIM_", files_clean$parameter_stable_id)
files_clean$parameter_stable_id <- gsub("^JA_X_", "JAX_", files_clean$parameter_stable_id)
files_clean$parameter_stable_id <- gsub("^MGP_C_SD_", "MGP_CSD_", files_clean$parameter_stable_id)
files_clean$parameter_stable_id <- gsub("^MGP_M_LN_", "MGP_MLN_", files_clean$parameter_stable_id)
files_clean$parameter_stable_id <- gsub("^MGP_I_MM_", "MGP_IMM_", files_clean$parameter_stable_id)
files_clean$parameter_stable_id <- gsub("^HRWLLA_CS_D_", "HRWLLA_CSD_", files_clean$parameter_stable_id)

# Ids with _0_0 or _00_ or _0_NN 
sum(grepl("_0_0[0-9]$|_00_[0-9]$|_0_[0-9]{2}$", files_clean$parameter_stable_id), na.rm = TRUE)
files_clean$parameter_stable_id[
  grepl("_0_0[0-9]$|_00_[0-9]$|_0_[0-9]{2}$", files_clean$parameter_stable_id) & 
    !is.na(files_clean$parameter_stable_id)]
# Fix _00_1 
files_clean$parameter_stable_id <- gsub("_00_([0-9])$", "_00\\1", files_clean$parameter_stable_id)
# Fix _0_01
files_clean$parameter_stable_id <- gsub("_0_([0-9]{2})$", "_0\\1", files_clean$parameter_stable_id)

# MGP patterns
sum(grepl("^MGP_[0-9]{1,2}_[0-9]{1,2}_[0-9]{3}_[0-9]{3}$", 
          files_clean$parameter_stable_id), na.rm = TRUE)
sum(grepl("^MGP_IMM_[0-9]+_[0-9]_[0-9]{3}$", 
          files_clean$parameter_stable_id), na.rm = TRUE)
files_clean$parameter_stable_id[
  grepl("^MGP_[0-9]{1,2}_[0-9]{1,2}_|^MGP_IMM_[0-9]+_[0-9]_", 
        files_clean$parameter_stable_id) & 
    !is.na(files_clean$parameter_stable_id)]
files_clean$parameter_stable_id <- gsub("^MGP_IMM_([0-9]+)_([0-9])_", "MGP_IMM_\\1\\2_", files_clean$parameter_stable_id)
files_clean$parameter_stable_id <- gsub("^MGP_0([0-9])_([0-9])_", "MGP_0\\1\\2_", files_clean$parameter_stable_id)

# Restore MGP
# Rows that were originally M-G-P
mgp_original <- !is.na(files0$parameter_stable_id) & 
  grepl("^M-G-P_", files0$parameter_stable_id)

# Current parameter_id MGP 
mgp_current <- !is.na(files_clean$parameter_stable_id) & 
  grepl("^MGP_", files_clean$parameter_stable_id)

# Restore to M-G-P
restore <- mgp_current & mgp_original
sum(restore)

files_clean$parameter_stable_id[restore] <- sub("^MGP_", "M-G-P_", 
                                         files_clean$parameter_stable_id[restore])
stray <- files_clean$parameter_stable_id[
  grepl("MG_P_|_0_[0-9]{2}_|_1_[0-9]{2}_|C_SD_|_00_[0-9]_", 
        files_clean$parameter_stable_id) & !is.na(files_clean$parameter_stable_id)]
stray
files_clean$parameter_stable_id <- gsub("^MG_P_", "MGP_", files_clean$parameter_stable_id)
files_clean$parameter_stable_id <- gsub("_0_([0-9]{2})_", "_0\\1_", files_clean$parameter_stable_id)
files_clean$parameter_stable_id <- gsub("_1_([0-9]{2})_", "_1\\1_", files_clean$parameter_stable_id)
files_clean$parameter_stable_id <- gsub("^JAXLA_C_SD_", "JAXLA_CSD_", files_clean$parameter_stable_id)
files_clean$parameter_stable_id <- gsub("_00_([0-9])_", "_00\\1_", files_clean$parameter_stable_id)
files_clean$parameter_stable_id <- sub("^MGP_([0-9]{3}_)", "M-G-P_\\1", files_clean$parameter_stable_id)

yes <- !is.na(files_clean$parameter_stable_id)
n_ids <- tapply(files_clean$parameter_stable_id[yes], files_clean$parameter_name[yes],
                function(x) length(unique(x)))
single <- names(n_ids)[n_ids == 1]

lookup <- tapply(files_clean$parameter_stable_id[yes], files_clean$parameter_name[yes], function(x) x[1])
fill   <- unname(lookup[files_clean$parameter_name])

safe <- is.na(files_clean$parameter_stable_id) & files_clean$parameter_name %in% single & !is.na(fill)
sum(safe)
files_clean$parameter_stable_id[safe] <- fill[safe]
files_clean$parameter_stable_id[files_clean$source_file == "an8542598270.csv"] <- "IMPC_HEM_005_001"
files_clean$parameter_stable_id[files_clean$source_file == "an9837662886.csv"] <- "IMPC_HEM_029_001"

# Check gene accession id
table(nchar(files_clean$gene_accession_id), useNA = "ifany") 
files_clean$gene_accession_id[which(!grepl("^MGI:[0-9]+$", files_clean$gene_accession_id))]

# Check gene symbol
table(nchar(files_clean$gene_symbol), useNA = "ifany") 
files_clean$gene_symbol[which(nchar(files_clean$gene_symbol) > 13)]
files_clean$gene_symbol[
  !is.na(files_clean$gene_symbol) &
    !grepl("^[A-Za-z0-9]+$", files_clean$gene_symbol)]

# Clean gene symbol values that contains none alphanumerical characters
files_clean$gene_symbol <- gsub("[^A-Za-z0-9]", "", files_clean$gene_symbol)

# Find lowercase-first gene symbols
files_clean$gene_symbol[files_clean$gene_symbol %in% "4933427D14RIK"] <- "4933427D14Rik"
lower_first <- !is.na(files_clean$gene_symbol) & grepl("^[a-z]", files_clean$gene_symbol)

files_clean$gene_symbol[lower_first] <- str_to_title(files_clean$gene_symbol[lower_first])
still_caps <- !is.na(files_clean$gene_symbol) & 
  grepl("^[A-Z0-9]+$", files_clean$gene_symbol) &
  !files_clean$gene_symbol %in% exclude

files_clean$gene_symbol[still_caps] <- str_to_title(files_clean$gene_symbol[still_caps])

# NA in gene symbols
sum(is.na(files_clean$gene_symbol))
which(is.na(files_clean$gene_symbol))
files_clean$gene_symbol[files_clean$gene_accession_id == "MGI:1919336" & is.na(files_clean$gene_symbol)] <- "Slc39a5"
files_clean$gene_symbol[files_clean$gene_accession_id == "MGI:1934765" & is.na(files_clean$gene_symbol)] <- "Gpnmb"
files_clean$allele_symbol[files_clean$source_file == "an2255236954.csv"] <- "Slc39a5<tm1b(KOMP)Wtsi>"
files_clean$allele_symbol[files_clean$source_file == "an3383430147.csv"] <- "Gpnmb<tm1.1(KOMP)Vlcg>"

# Check allele symbol
table(nchar(files_clean$allele_symbol), useNA = "ifany") 
# Build a function that allows allele symbol values to follow the SOP
files_clean$allele_symbol <- gsub("[^A-Za-z0-9.()<>-]", "", files_clean$allele_symbol)

# Prefix 
prefix <- sub("<.*$", "", files_clean$allele_symbol)
prefix_bad <- !is.na(prefix) & !is.na(files_clean$gene_symbol) &
  prefix != files_clean$gene_symbol &
  tolower(prefix) == tolower(files_clean$gene_symbol)

sum(prefix_bad)

files_clean$allele_symbol[prefix_bad] <- paste0(
  files_clean$gene_symbol[prefix_bad],
  sub("^[^<]*", "", files_clean$allele_symbol[prefix_bad])
)

# Find rows with allele symbol prefix that does not match gene symbol
sum(prefix == files_clean$gene_symbol, na.rm = TRUE)
# Doesnt match because of alphabetical case
sum(tolower(prefix) == tolower(files_clean$gene_symbol) & 
                          prefix != files_clean$gene_symbol, na.rm = TRUE) 
# Containes extra punctuations 
sum(gsub("[^A-Za-z0-9]", "", prefix) == files_clean$gene_symbol &
      prefix != files_clean$gene_symbol, na.rm = TRUE)
# Genuinely doesnt match
sum(prefix != files_clean$gene_symbol &
                          tolower(prefix) != tolower(files_clean$gene_symbol) &
                          gsub("[^A-Za-z0-9]", "", prefix) != files_clean$gene_symbol &
                          !is.na(prefix) & !is.na(files_clean$gene_symbol))
# Fix manually
typos <- prefix != files_clean$gene_symbol &
  tolower(prefix) != tolower(files_clean$gene_symbol) &
  gsub("[^A-Za-z0-9]", "", prefix) != files_clean$gene_symbol &
  !is.na(prefix) & !is.na(files_clean$gene_symbol)
files_clean[typos, c("gene_symbol", "allele_symbol", "source_file")]  # 18062      Chmp4c Chmp4<tm1b(EUCOMM)Wtsi> an6816348624.csv & 18792        Maea        tm1b(EUCOMM)Wtsi> an7050623477.csv
# Fix it manually
files_clean$allele_symbol[files_clean$source_file == "an6816348624.csv"] <- "Chmp4c<tm1b(EUCOMM)Wtsi>"
files_clean$allele_symbol[files_clean$source_file == "an7050623477.csv"] <- "Maea<tm1b(EUCOMM)Wtsi>"

# Fix the ones with extra punctuations
punc <- gsub("[^A-Za-z0-9]", "", prefix) == files_clean$gene_symbol &
  prefix != files_clean$gene_symbol &
  !is.na(prefix) & !is.na(files_clean$gene_symbol)

files_clean$allele_symbol[punc] <- paste0(
  files_clean$gene_symbol[punc],
  sub("^[^<]*", "", files_clean$allele_symbol[punc]))

# Find rows with allele symbol prefix that does not match gene symbol
sum(prefix == files_clean$gene_symbol, na.rm = TRUE)
# Doesnt match because of alphabetical case
sum(tolower(prefix) == tolower(files_clean$gene_symbol) & 
      prefix != files_clean$gene_symbol, na.rm = TRUE) #0
# Containes extra punctuations 
sum(gsub("[^A-Za-z0-9]", "", prefix) == files_clean$gene_symbol &
      prefix != files_clean$gene_symbol, na.rm = TRUE)
# Genuinely doesnt match
sum(prefix != files_clean$gene_symbol &
      tolower(prefix) != tolower(files_clean$gene_symbol) &
      gsub("[^A-Za-z0-9]", "", prefix) != files_clean$gene_symbol &
      !is.na(prefix) & !is.na(files_clean$gene_symbol))

# Suffix issue in allele symbol
suffix <- sub("^[^<]*", "", files_clean$allele_symbol)

# Structure checks
n_open  <- nchar(gsub("[^(]", "", suffix))
n_close <- nchar(gsub("[^)]", "", suffix))

# Clean them by inspecting allele symbols with extra opening/closing parentheses
# More closing ) than opening (
n_openp  <- nchar(gsub("[^(]", "", files_clean$allele_symbol))
n_closep <- nchar(gsub("[^)]", "", files_clean$allele_symbol))

rid_extra_closep <- function(x) {
  if (is.na(x)) return(NA)
  n_open  <- nchar(gsub("[^(]", "", x))
  n_close <- nchar(gsub("[^)]", "", x))
  if (n_close - n_open != 1) return(x)  
  
  p <- gsub(")", "", sub("\\(.*$", "", x), fixed = TRUE)
  b <- sub("^[^(]*\\(", "", x)
  f <- sub("^([^)]*\\)).*$", "\\1", b)
  r <- sub("^([^)]*)\\)", "\\1", sub("^[^)]*\\)", "", b))
  paste0(p, "(", f, r)
}

extra_p <- !is.na(files_clean$allele_symbol) & (n_closep - n_openp == 1)
which(extra_p)

# Clean allele symbol with extra unclose closing parentheses
files_clean$allele_symbol[extra_p] <- sapply(
  files_clean$allele_symbol[extra_p], rid_extra_closep)

sum(!is.na(files_clean$allele_symbol) & (n_closep - n_openp == 1))

# Check the allele symbol contains more than 1 closing parentheses
more_than_one_close <- !is.na(files_clean$allele_symbol) & (n_close - n_open > 1)
which(more_than_one_close) #23965
files_clean$source_file[23965]
# Change it manually
#not assumption. checked on IMPC website
files_clean$allele_symbol[files_clean$source_file == "an8688820284.csv"] <- "Ilrun<Gt(IST12471H5)Tigm>"

# Recompute
n_openp  <- nchar(gsub("[^(]", "", files_clean$allele_symbol))
n_closep <- nchar(gsub("[^)]", "", files_clean$allele_symbol))
# Find allele symbol with extra open parentheses next to >
one_more_openp <- !is.na(files_clean$allele_symbol) &
  (n_openp - n_closep == 1)
end_openp <- one_more_openp & grepl("\\(>$", files_clean$allele_symbol)
sum(end_openp) #19
table(files_clean$allele_symbol[end_openp])
# Fix it
files_clean$allele_symbol[end_openp] <- sub("\\($", ">", files_clean$allele_symbol[end_openp])
sum(grepl("\\(>$", files_clean$allele_symbol), na.rm = TRUE)

# Find allele symbol with extra open parentheses next to <
start_openp <- one_more_openp & grepl("<\\(", files_clean$allele_symbol)
sum(start_openp) # 26
table(files_clean$allele_symbol[start_openp])

files_clean$allele_symbol[start_openp] <- sub(
  "<\\(", "<", files_clean$allele_symbol[start_openp]
)

sum(grepl("<\\(", files_clean$allele_symbol), na.rm = TRUE)

# Recalculate parenthesis counts
n_openp  <- nchar(gsub("[^(]", "", files_clean$allele_symbol))
n_closep <- nchar(gsub("[^)]", "", files_clean$allele_symbol))

# Find and fix double opening parentheses
double_openp <- one_more_openp & grepl("\\(\\(", files_clean$allele_symbol)
files_clean$allele_symbol[double_openp] <- sub(
  "\\(\\(", "(", files_clean$allele_symbol[double_openp])

# Find and fix t(
t_openp <- one_more_openp & grepl("t\\(", files_clean$allele_symbol)
files_clean$allele_symbol[t_openp] <- sub(
  "t\\(", "t", files_clean$allele_symbol[t_openp]
)

sum(grepl("t\\(", files_clean$allele_symbol), na.rm = TRUE)

# Inspect empty parentheses separately
empty_open <- !is.na(files_clean$allele_symbol) &
  grepl("\\(\\)", files_clean$allele_symbol)
files_clean$allele_symbol[empty_open] #19 empty open and close ()

# Verify no empty parentheses left
sum(grepl("\\(\\)", files_clean$allele_symbol), na.rm = TRUE)

# Recalculate parenthesis counts
n_openp <- nchar(gsub("[^(]", "", files_clean$allele_symbol))
n_closep <- nchar(gsub("[^)]", "", files_clean$allele_symbol))

# Check excess opening parentheses
sum(n_openp > n_closep, na.rm = TRUE)

# Remaining empty parentheses
sum(grepl("\\(\\)", files_clean$allele_symbol), na.rm = TRUE)

# Remaining excess opening parentheses
sum(
  nchar(gsub("[^(]", "", files_clean$allele_symbol)) >
    nchar(gsub("[^)]", "", files_clean$allele_symbol)),
  na.rm = TRUE)

# Fix manually (based on structural consistency, but double checked on MGI)
files_clean[empty_open, c("allele_symbol", "source_file")]

files_clean$allele_symbol[files_clean$source_file == "an1545519298.csv"] <- "Dgkq<tm1b(KOMP)Wtsi>"

files_clean$allele_symbol[files_clean$source_file == "an1583612484.csv"] <- "Otp<tm1b(EUCOMM)Wtsi>"

files_clean$allele_symbol[files_clean$source_file == "an2259783465.csv"] <- "Mfsd2b<tm1a(KOMP)Wtsi>"

files_clean$allele_symbol[files_clean$source_file == "an2998583236.csv"] <- "Apoo<tm1b(KOMP)Wtsi>"

files_clean$allele_symbol[files_clean$source_file == "an3457457491.csv"] <- "Cyp2b13<tm1b(KOMP)Wtsi>"

files_clean$allele_symbol[files_clean$source_file == "an3557101403.csv"] <- "Armc2<tm1b(EUCOMM)Hmgu>"

files_clean$allele_symbol[files_clean$source_file == "an3712185657.csv"] <- "Prkcz<tm1a(EUCOMM)Wtsi>"

files_clean$allele_symbol[files_clean$source_file == "an3876489257.csv"] <- "Rln1<tm1.1(KOMP)Vlcg>"

files_clean$allele_symbol[files_clean$source_file == "an4032213073.csv"] <- "4921509C19Rik<tm1.1(KOMP)Vlcg>"

files_clean$allele_symbol[files_clean$source_file == "an4147389031.csv"] <- "Dhodh<tm1b(EUCOMM)Wtsi>"

files_clean$allele_symbol[files_clean$source_file == "an4960465112.csv"] <- "Adig<tm1.1(KOMP)Vlcg>"

files_clean$allele_symbol[files_clean$source_file == "an5180948747.csv"] <- "Prkab1<tm1b(KOMP)Wtsi>"

files_clean$allele_symbol[files_clean$source_file == "an5296996415.csv"] <- "KLHL3<TM1B(KOMP)Wtsi>"

files_clean$allele_symbol[files_clean$source_file == "an5589161719.csv"] <- "Cep97<tm1.1(KOMP)Vlcg>"

files_clean$allele_symbol[files_clean$source_file == "an5799959646.csv"] <- "Jag2<tm1b(KOMP)Wtsi>"

files_clean$allele_symbol[files_clean$source_file == "an5911586075.csv"] <- "Nxn<tm1b(EUCOMM)Wtsi>"

files_clean$allele_symbol[files_clean$source_file == "an8114939282.csv"] <- "Ift74<tm1b(EUCOMM)Hmgu>"

files_clean$allele_symbol[files_clean$source_file == "an9695012536.csv"] <- "Ficd<tm1b(EUCOMM)Hmgu>"

files_clean$allele_symbol[files_clean$source_file == "an9876539008.csv"] <- "Slc25a28<tm1b(EUCOMM)Wtsi>"

# Find an open parenthesis bracket immediately after a paired closed parentheses bracket )
paren_after_close <- grepl("\\)\\(", files_clean$allele_symbol) & !is.na(files_clean$allele_symbol)
sum(paren_after_close)
table(files_clean$allele_symbol[paren_after_close])

# Fix )(
files_clean$allele_symbol[paren_after_close] <- sub("\\)\\(", ")", files_clean$allele_symbol[paren_after_close])
sum(grepl("\\(\\(", files_clean$allele_symbol), na.rm = TRUE)

# Recalculate parenthesis counts using the current allele symbols
n_openp <- nchar(gsub("[^(]", "", files_clean$allele_symbol))
n_closep <- nchar(gsub("[^)]", "", files_clean$allele_symbol))

# More than one extra closing parenthesis
more_than_one_close <- !is.na(files_clean$allele_symbol) &
  (n_closep - n_openp > 1)

sum(more_than_one_close)
table(files_clean$allele_symbol[one_more_openp])

# Identify all allele symbol suffix
ending <- sub("^.*\\)", "", files_clean$allele_symbol)
ending <- sub(">$", "", ending)

# Create a vector with correct case
case_cap <- c(
  "hmgu" = "Hmgu",
  "vlcg" = "Vlcg",
  "wtsi" = "Wtsi",
  "mbp"  = "Mbp",
  "tigm" = "Tigm",
  "mfgc" = "Mfgc")

# Fix case for exact matches
ending_clean <- gsub("[^A-Za-z]", "", ending)
ending_clean <- ifelse(tolower(ending_clean) %in% names(case_cap),
                       case_cap[tolower(ending_clean)],
                       ending_clean)
changed <- ending != ending_clean & !is.na(files_clean$allele_symbol)

files_clean$allele_symbol[changed] <- paste0(
  sub("\\)[^)]*$", ")", files_clean$allele_symbol[changed]),
  ending_clean[changed], ">")

ending <- sub("^.*\\)", "", files_clean$allele_symbol)
ending <- sub(">$", "", ending)
ending_clean <- gsub("[^A-Za-z]", "", ending)

# Fix prefix+extra
ex_suffix <- grepl("^[A-Z]+(Hmgu|Vlcg|Wtsi|Mbp|Tigm|Mfgc)$", ending_clean) &
  !ending_clean %in% c("Hmgu", "Vlcg", "Wtsi", "Mbp", "Tigm", "Mfgc") &
  !is.na(files_clean$allele_symbol)

# Extract ending
ending_fixed <- sub("^[A-Z]+(Hmgu|Vlcg|Wtsi|Mbp|Tigm|Mfgc)$", "\\1", ending_clean)

sum(ex_suffix) #69

# Clean odd suffix in allele symbol
files_clean$allele_symbol[ex_suffix] <- paste0(
  sub("\\)[^)]*$", ")", files_clean$allele_symbol[ex_suffix]),
  ending_fixed[ex_suffix],
  ">")

ending <- sub("^.*\\)", "", files_clean$allele_symbol)
ending <- sub(">$", "", ending)

files_clean[ending %in% c("Mfgc", "COMMfgc"), 
            c("allele_symbol", "gene_symbol", "source_file")] #19189     Trpc6<tm1.1(N)Mfgc>       Trpc6 an7175371571.csv

# Fix 19189     Trpc6<tm1.1(N)Mfgc>       Trpc6 an7175371571.csv manually (verified with MGI)
files_clean$allele_symbol[files_clean$source_file == "an7175371571.csv"] <- "Trpc6<tm1.1(NCOM)Mfgc>"

# Check allele_symbol
n_openp  <- nchar(gsub("[^(]", "", files_clean$allele_symbol))
n_closep <- nchar(gsub("[^)]", "", files_clean$allele_symbol))
sum(!is.na(files_clean$allele_symbol) & (n_openp != n_closep))

imbalanced <- !is.na(files_clean$allele_symbol) & (n_openp != n_closep)
sum(imbalanced)
table(files_clean$allele_symbol[imbalanced])

# Any alleles with letter ( letter 
has_mid_paren <- grepl("([A-Za-z0-9.])\\(([A-Za-z0-9.])", files_clean$allele_symbol) & 
  !is.na(files_clean$allele_symbol)
sum(has_mid_paren)

# Extract what's between the first ( and the first ) after it
inside_parens <- regmatches(
  files_clean$allele_symbol,
  regexpr("\\([^()]*\\)", files_clean$allele_symbol))
# Remove the parens themselves
inside_parens <- gsub("[()]", "", inside_parens)

# Show everything
sort(table(inside_parens), decreasing = TRUE) #13 has (M) in brackets: 12 is EUCOMM, 1 is KOMP (find & fix manually)

# Fix ONE (M) manually
files_clean$allele_symbol[files_clean$source_file == "an1639026828.csv"] <- "Coq9<tm1a(KOMP)Wtsi>"

inside_parens <- gsub("[()]", "", regmatches(files_clean$allele_symbol,
                                             regexpr("\\([^()]*\\)", files_clean$allele_symbol)))
# Clean all (KOMP)
files_clean$allele_symbol <- gsub("(K)", "(KOMP)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(P)", "(KOMP)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(MP)", "(KOMP)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(OMP)", "(KOMP)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(KO)", "(KOMP)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(KOM)", "(KOMP)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(komp)", "(KOMP)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(-KOMP)", "(KOMP)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(.KOMP)", "(KOMP)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(K-OMP)", "(KOMP)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(K.OMP)", "(KOMP)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(KO-MP)", "(KOMP)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(KO.MP)", "(KOMP)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(KOM-P)", "(KOMP)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(KOM.P)", "(KOMP)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(KOMP.)", "(KOMP)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(KOMP-)", "(KOMP)", files_clean$allele_symbol, fixed = TRUE)

# Clean all (EUCOMM)
files_clean$allele_symbol <- gsub("(E)",      "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(EU)",     "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(EUC)",    "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(EUCOM)",  "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(COMM)",   "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(UCOMM)",  "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(M)",      "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(MM)",     "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(OMM)",    "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(eucomm)", "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(-EUCOMM)", "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(.EUCOMM)", "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(E-UCOMM)", "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(E.UCOMM)", "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(EU-COMM)", "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(EU.COMM)", "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(EUC-OMM)", "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(EUC.OMM)", "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(EUCO-MM)", "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(EUCO.MM)", "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(EUCOM-M)", "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(EUCOM.M)", "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(EUCOMM.)", "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(EUCOMM-)", "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(eu.comm)", "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)
files_clean$allele_symbol <- gsub("(EUCO)", "(EUCOMM)", files_clean$allele_symbol, fixed = TRUE)

# Check if () is cleaned
inside_parens <- gsub("[()]", "", regmatches(files_clean$allele_symbol,
                                             regexpr("\\([^()]*\\)", files_clean$allele_symbol)))
sum(!grepl("\\([^()]*\\)", files_clean$allele_symbol)) #323

no_parens <- !is.na(files_clean$allele_symbol) & 
  !grepl("\\([^()]*\\)", files_clean$allele_symbol)

table(files_clean$allele_symbol[no_parens]) #30 in total 
sum(is.na(files_clean$allele_symbol)) #293

# Fix caplocks
# Create a function to get rid of caplocks
fix_caplocks <- function(x){
  if (is.na(x) || !grepl("\\(", x)) return(x)
  gene   = sub("<.*$", "", x)
  middle = gsub("^.*<|>$", "", x)
  
  type    = tolower(sub("\\(.*$", "", middle))          
  project = sub("^.*\\((.*)\\).*$", "\\1", middle)      
  lab     = sub("^.*\\)", "", middle)                   
  lab     = paste0(toupper(substr(lab, 1, 1)), tolower(substring(lab, 2)))  
  
  paste0(gene, "<", type, "(", project, ")", lab, ">")
}
fix_caplocks("MTF1<TM1B(KOMP)WTSI>")

all_caps <- !is.na(files_clean$allele_symbol) & 
  grepl("^[A-Z0-9<>().-]+$", files_clean$allele_symbol)
files_clean$allele_symbol[all_caps] <- sapply(files_clean$allele_symbol[all_caps],
                                              fix_caplocks, USE.NAMES = FALSE)

# Fix allele symbol that has caplocks prefix that matches with gene symbol
prefix <- sub("<.*$", "", files_clean$allele_symbol) 
# Find rows with allele symbol prefix that does not match gene symbol
sum(prefix == files_clean$gene_symbol, na.rm = TRUE)

# Doesnt match because of alphabetical case
sum(tolower(prefix) == tolower(files_clean$gene_symbol) & 
      prefix != files_clean$gene_symbol, na.rm = TRUE) #157

prefix_cap <- !is.na(prefix) & !is.na(files_clean$gene_symbol) &
  prefix != files_clean$gene_symbol &
  tolower(prefix) == tolower(files_clean$gene_symbol)

files_clean$allele_symbol[prefix_cap] <- paste0(
  files_clean$gene_symbol[prefix_cap],
  sub("^[^<]*", "", files_clean$allele_symbol[prefix_cap]))

prefix <- sub("<.*$", "", files_clean$allele_symbol)
sum(prefix == files_clean$gene_symbol, na.rm = TRUE)   #27490

sum(tolower(prefix) == tolower(files_clean$gene_symbol) & 
      prefix != files_clean$gene_symbol, na.rm = TRUE)   #0

sum(prefix != files_clean$gene_symbol & 
      tolower(prefix) != tolower(files_clean$gene_symbol) & 
      !is.na(prefix) & !is.na(files_clean$gene_symbol))  # 1

# Find gene symbol with NA but has gene symbol in allele prefix
gene_na <- is.na(files_clean$gene_symbol) & !is.na(files_clean$allele_symbol)

# Extract prefix from allele
recover <- gene_na & grepl("^[A-Za-z0-9]+$", prefix) & nchar(prefix) > 0
files_clean$gene_symbol[recover] <- prefix[recover]    
# Still NA
sum(is.na(files_clean$gene_symbol))
still_na <- is.na(files_clean$gene_symbol)

# Rows where gene_symbol is NA AND allele_symbol is NA
both_na <- still_na & is.na(files_clean$allele_symbol)

files_clean[both_na, c("gene_symbol", "allele_symbol", "gene_accession_id", "source_file")]

allele_present <- still_na & !is.na(files_clean$allele_symbol)

# Remove punctuation from prefix keep only alphanumeric
files_clean$allele_symbol <- paste0(
  gsub("[^A-Za-z0-9]", "", sub("<.*$", "", files_clean$allele_symbol)),
  sub("^[^<]*", "", files_clean$allele_symbol))

prefix <- sub("<.*$", "", files_clean$allele_symbol)

recover <- gene_na & !is.na(prefix) & grepl("^[A-Za-z0-9]+$", prefix) & nchar(prefix) > 0
sum(recover)

files_clean$gene_symbol[recover] <- prefix[recover]

# Gene symbol NA count
sum(is.na(files_clean$gene_symbol))

# Allele symbol NA count
sum(is.na(files_clean$allele_symbol))

# Prefix matches gene_symbol
prefix <- sub("<.*$", "", files_clean$allele_symbol)
sum(prefix == files_clean$gene_symbol, na.rm = TRUE) #Match: 27743 
sum(tolower(prefix) == tolower(files_clean$gene_symbol) & 
      prefix != files_clean$gene_symbol, na.rm = TRUE) #Case mismatch: 0
sum(prefix != files_clean$gene_symbol &
      tolower(prefix) != tolower(files_clean$gene_symbol) &
      !is.na(prefix) & !is.na(files_clean$gene_symbol)) #Genuinely diff: 0

# Parenthesis balance
n_open  <- nchar(gsub("[^(]", "", files_clean$allele_symbol))
n_close <- nchar(gsub("[^)]", "", files_clean$allele_symbol))
sum(!is.na(files_clean$allele_symbol) & (n_open != n_close))

# Inside parenthesis values
inside_parens <- gsub("[()]", "", regmatches(files_clean$allele_symbol,
                                             regexpr("\\([^()]*\\)", files_clean$allele_symbol)))


# Rows that contain more than 2 < or >
multi_bracket <- grepl(".*<.*<.*", files_clean$allele_symbol) &
  !is.na(files_clean$allele_symbol)
sum(multi_bracket)
files_clean[multi_bracket, c("allele_symbol", "gene_symbol", "source_file")]

# Find allele symbols with multiple opening parenthesis brackets
n_open  <- nchar(gsub("[^(]", "", files_clean$allele_symbol))
n_close <- nchar(gsub("[^)]", "", files_clean$allele_symbol))
imbalanced <- !is.na(files_clean$allele_symbol) & (n_open != n_close)
sum(imbalanced)
table(files_clean$allele_symbol[imbalanced])

# Everything after <, before the first (
tm_part <- sub("^.*<", "", files_clean$allele_symbol)
tm_part <- sub("\\(.*$", "", tm_part)

# Remove doubled project — keep last (...) group
imbalanced <- !is.na(files_clean$allele_symbol) & 
  (nchar(gsub("[^(]", "", files_clean$allele_symbol)) != 
     nchar(gsub("[^)]", "", files_clean$allele_symbol)))

fix_doubled <- function(x) {
  if (is.na(x)) return(NA)
  prefix  <- sub("<.*$", "", x)
  tm_part <- sub("^.*<", "", x)
  tm_part <- sub("\\(.*$", "", tm_part)
  tm_part <- gsub("\\(", "", tm_part)   
  groups  <- regmatches(x, gregexpr("\\([^()]*\\)", x))[[1]]
  if (length(groups) < 2) return(x)
  last_group <- groups[length(groups)]
  ending     <- sub("^.*\\)", "", x)
  paste0(prefix, "<", tm_part, last_group, ending)
}

files_clean$allele_symbol[imbalanced] <- sapply(
  files_clean$allele_symbol[imbalanced], fix_doubled)

# Strip stray ( right after <tm
files_clean$allele_symbol <- gsub("<tm\\(", "<tm", files_clean$allele_symbol)

# Verify
n_open  <- nchar(gsub("[^(]", "", files_clean$allele_symbol))
n_close <- nchar(gsub("[^)]", "", files_clean$allele_symbol))
sum(!is.na(files_clean$allele_symbol) & (n_open != n_close))
sum(grepl("<tm\\(", files_clean$allele_symbol), na.rm = TRUE)

n_open  <- nchar(gsub("[^(]", "", files_clean$allele_symbol))
n_close <- nchar(gsub("[^)]", "", files_clean$allele_symbol))
still_bad <- !is.na(files_clean$allele_symbol) & (n_open != n_close)

sum(still_bad)
table(files_clean$allele_symbol[still_bad])

# Fix doubled project
files_clean$allele_symbol <- gsub("\\([A-Z.]*\\(", "(", files_clean$allele_symbol)

# Fix tm1.(1 
files_clean$allele_symbol <- gsub("(tm[0-9.]+)\\(([0-9.]+)", "\\1\\2", files_clean$allele_symbol)
# Fix tm1a/b
files_clean$allele_symbol <- gsub("tm1\\(([ab])", "tm1\\1", files_clean$allele_symbol)

n_open  <- nchar(gsub("[^(]", "", files_clean$allele_symbol))
n_close <- nchar(gsub("[^)]", "", files_clean$allele_symbol))
sum(!is.na(files_clean$allele_symbol) & (n_open != n_close))

n_open  <- nchar(gsub("[^(]", "", files_clean$allele_symbol))
n_close <- nchar(gsub("[^)]", "", files_clean$allele_symbol))
still_bad <- !is.na(files_clean$allele_symbol) & (n_open != n_close)

no_paren_current <- !is.na(files_clean$allele_symbol) & 
  !grepl("\\(", files_clean$allele_symbol)
idx <- match(files_clean$source_file, files0$source_file)
sum(is.na(idx))
files_clean$allele_symbol[no_paren_current] <- files0$allele_symbol[idx[no_paren_current]]

no_paren <- !grepl("\\(", files_clean$allele_symbol) & !is.na(files_clean$allele_symbol)

files_clean$allele_symbol[no_paren] <- 
  gsub("[^A-Za-z0-9.<>]", "", files_clean$allele_symbol[no_paren])

# For no-paren alleles that are all caps
all_caps_noparen <- no_paren & grepl("^[A-Z0-9<>]+$", files_clean$allele_symbol)

# Lowercase, then fix prefix to match gene_symbol
files_clean$allele_symbol[all_caps_noparen] <- 
  tolower(files_clean$allele_symbol[all_caps_noparen])

# Sync prefix to gene_symbol
prefix <- sub("<.*$", "", files_clean$allele_symbol)
prefix_bad <- !is.na(prefix) & !is.na(files_clean$gene_symbol) &
  prefix != files_clean$gene_symbol &
  tolower(prefix) == tolower(files_clean$gene_symbol)

files_clean$allele_symbol[prefix_bad] <- paste0(
  files_clean$gene_symbol[prefix_bad],
  sub("^[^<]*", "", files_clean$allele_symbol[prefix_bad]))

files_clean$allele_symbol <- gsub("narl>", "Narl>", files_clean$allele_symbol)

n_gt <- nchar(gsub("[^>]", "", files_clean$allele_symbol))
sum(!is.na(files_clean$allele_symbol) & n_gt > 1)

# Valid tm
valid_tm <- c("tm1","tm1a","tm1b","tm1.1","tm1e","tm1e.1",
              "tm2","tm2.1","tm2a","tm2b","tm2e","tm2e.1",
              "tm3a","tm3b","tm4b","Gt")

tm_part <- sub("^.*<", "", files_clean$allele_symbol)
tm_part <- sub("\\(.*$", "", tm_part)
sum(!tm_part %in% valid_tm & !is.na(files_clean$allele_symbol))
table(tm_part[!tm_part %in% valid_tm & !is.na(files_clean$allele_symbol)])

# Create a function that corrects all tm
tm1.1_correct <- list("tm1.1" = "^\\.*t\\.*m\\.*1\\.+1\\.*$")
hyphens_ <- gsub("-", "", tm_part)

fix_tm <- function(x, list) {
  for (ii in seq_along(list)) {
    x[grepl(list[[ii]], x, ignore.case = TRUE)] <- names(list)[ii]
  }
  x
}

# Apply
tm1.1_fixed <- fix_tm(hyphens_, tm1.1_correct)

# Find rows corrected to tm1.1
row_tm <- !is.na(tm1.1_fixed) & tm1.1_fixed == "tm1.1"

# Update the original allele_symbol values
files_clean$allele_symbol[row_tm] <- mapply(
  function(x, old_tm) {
    sub(old_tm, "tm1.1", x, fixed = TRUE)
  },
  files_clean$allele_symbol[row_tm],
  tm_part[row_tm]
)

tm_part <- sub("^.*<", "", files_clean$allele_symbol)
tm_part <- sub("\\(.*$", "", tm_part)

table(tm_part, useNA = "ifany") #tm1e-.1 

# Find & fix manually
files_clean$allele_symbol[files_clean$source_file == "an7515700638.csv"] <- "Stag3<tm1e.1(KOMP)Wtsi>"

# Find duplicated row with duplicated analysis id/ gene_accession id
dups <- duplicated(files_clean$analysis_id) | 
  duplicated(files_clean$analysis_id, fromLast = TRUE)
dups_all <- files_clean[, !names(files_clean) %in% "source_file"]
dups_all[duplicated(dups_all), ]

# Include source_file to remove the entire duplicated row
table(grepl("_1\\.csv$", files_clean$source_file)) #66 dups now
files_clean[
  grepl("_1\\.csv$", files_clean$source_file) &
    !duplicated(dups_all, fromLast = TRUE),
  c("analysis_id", "source_file")]

# Remove dups
# it assumes _1.csv files sort before original
remove_rows <- grepl("_1\\.csv$", files_clean$source_file) &
  duplicated(dups_all, fromLast = TRUE)
files_clean <- files_clean[!remove_rows, ]

# Check
table(grepl("_1\\.csv$", files_clean$source_file)) #7 dups now

lacz_fill <- c("lacz_colon", "lacz_heart", "lacz_liver", "lacz_skin")
cp   <- files0[grepl("_1\\.csv$", files0$source_file), ]
orig <- files_clean[match(sub("_1\\.csv$", ".csv", cp$source_file), files_clean$source_file), ]
for (col in lacz_fill) {
  i <- which(is.na(orig[[col]]) & !is.na(cp[[col]]))
  for (k in i) {
    fixed <- fix_values(cp[[col]][k], correct_lacz, "[^A-Za-z]")
    if (fixed %in% correct_lacz)
      files_clean[[col]][files_clean$source_file == orig$source_file[k]] <- fixed
  }
}
# Remove the 7 dups 
files_clean <- files_clean[!grepl("_1\\.csv$", files_clean$source_file), ]

# Rename column to follow SOP
names(files_clean)[names(files_clean) == "parameter_stable_id"] <- "parameter_id"
names(files_clean)[names(files_clean) == "p_value"] <- "pvalue"

# Final quality control
# Dimensions
dim(files_clean)

# Missing values
colSums(is.na(files_clean))

# Unique analysis IDs
sum(duplicated(files_clean$analysis_id))

# Invalid p-values
sum(files_clean$pvalue < 0 | files_clean$pvalue > 1,
    na.rm = TRUE)

# Allele-symbol parenthesis balance
n_open <- nchar(gsub("[^(]", "", files_clean$allele_symbol))
n_close <- nchar(gsub("[^)]", "", files_clean$allele_symbol))

sum(!is.na(files_clean$allele_symbol) &
      n_open != n_close)

# Remaining duplicate records
sum(duplicated(files_clean))

# Remaining duplicate source files
sum(grepl("_1\\.csv$", files_clean$source_file))

write.csv(files_clean, "files_clean_FINAL.csv", row.names = FALSE)



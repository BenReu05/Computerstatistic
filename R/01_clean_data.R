library(readr)
library(here)

clean_diabetes_data <- function(raw_data_path = here::here("data", "raw", "diabetic_data.csv")) {
  #load
  raw_df <- readr::read_csv(
    raw_data_path,
    na = c("?", "NA", ""),
    show_col_types = FALSE
  )
  
  diabetes_data <- raw_df
  
  #remove deceased patients (as they can´t be readmitted...)
  diabetes_data <- diabetes_data[!diabetes_data$discharge_disposition_id %in% c(11, 19, 20, 21), ]
  
  # drop weight and payer id column
  diabetes_data$weight <- NULL
  diabetes_data$payer_code <- NULL
  
  #add Missing 
  diabetes_data$medical_specialty[is.na(diabetes_data$medical_specialty)] <- "Missing"
  diabetes_data$medical_specialty <- factor(diabetes_data$medical_specialty)
  
  #remove rows with missing race or diag1 entry
  diabetes_data <- diabetes_data[!is.na(diabetes_data$race) & !is.na(diabetes_data$diag_1), ]
  
  
  
  
  #binary outcome
  diabetes_data$readmitted_30d <- factor(
    ifelse(diabetes_data$readmitted == "<30", 1L, 0L),
    levels = c(0, 1),
    labels = c("No", "Yes")
  )
  
  #recode diag2 and diag3 NAs to "None"
  diabetes_data$diag_2[is.na(diabetes_data$diag_2)] <- "None"
  diabetes_data$diag_3[is.na(diabetes_data$diag_3)] <- "None"
  
  #group ICD-9 diagnosis codes into broad buckets
  for (col in c("diag_1", "diag_2", "diag_3")) {
    x <- as.character(diabetes_data[[col]])
    num <- suppressWarnings(as.numeric(sub("\\..*$", "", x)))
    grp <- ifelse(x %in% c("None", "Missing"), x, "Other")
    
    grp[!is.na(num) & num == 250] <- "Diabetes"
    grp[!is.na(num) & ((num >= 390 & num <= 459) | num == 785)] <- "Circulatory"
    grp[!is.na(num) & ((num >= 460 & num <= 519) | num == 786)] <- "Respiratory"
    grp[!is.na(num) & ((num >= 520 & num <= 579) | num == 787)] <- "Digestive"
    grp[!is.na(num) & ((num >= 580 & num <= 629) | num == 788)] <- "Genitourinary"
    grp[!is.na(num) & num >= 710 & num <= 739] <- "Musculoskeletal"
    grp[!is.na(num) & num >= 140 & num <= 239] <- "Neoplasms"
    grp[!is.na(num) & num >= 800 & num <= 999] <- "Injury"
    
    diabetes_data[[paste0(col, "_grp")]] <- factor(grp)
  }
  
  
  diabetes_data$A1Cresult <- factor(diabetes_data$A1Cresult, levels = c("None", "Norm", ">7", ">8"))
  # gives the HbA1c Test result. (>8 signifies highly uncontrolled blood sugar)
  
  diabetes_data$change    <- factor(diabetes_data$change,    levels = c("No", "Ch"))
  #change in medication 
  
  diabetes_data$race      <- factor(diabetes_data$race)
  diabetes_data$gender    <- factor(diabetes_data$gender)
  diabetes_data$age       <- factor(diabetes_data$age)
  
  #only the first encounter for each unique patient_nbr
  diabetes_data <- diabetes_data[!duplicated(diabetes_data$patient_nbr), ]
  
  message("Original: ", nrow(raw_df), " rows | Retained: ", nrow(diabetes_data), " rows")
  return(diabetes_data)
}




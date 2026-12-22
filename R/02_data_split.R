library(here)

make_train_test_split <- function(
    clean_rds_path = here::here("data", "processed", "diabetic_data_clean.rds"),
    out_dir = here::here("data", "processed"),
    prop_train = 0.80,
    seed = 2026
) {
  set.seed(seed)
  df <- readRDS(clean_rds_path)
  
  # Drop identifier columns from modeling features (keep patient_nbr only if doing cluster checks)
  y <- df$readmitted_30d
  idx_yes <- which(y == "Yes")
  idx_no  <- which(y == "No")
  
  train_yes <- sample(idx_yes, size = floor(prop_train * length(idx_yes)))
  train_no  <- sample(idx_no,  size = floor(prop_train * length(idx_no)))
  train_idx <- sort(c(train_yes, train_no))
  
  train_df <- df[train_idx, ]
  test_df  <- df[-train_idx, ]
  
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  saveRDS(train_df, file.path(out_dir, "train_df.rds"))
  saveRDS(test_df,  file.path(out_dir, "test_df.rds"))
  
  message("Train rows: ", nrow(train_df), " | Test rows: ", nrow(test_df))
  invisible(list(train = train_df, test = test_df))
}
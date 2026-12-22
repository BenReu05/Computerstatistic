library(ggplot2)
library(dplyr)
library(here)

run_eda_and_diagnostics <- function(train_df, out_fig_dir = here::here("presentation", "pitch")) {
  dir.create(out_fig_dir, recursive = TRUE, showWarnings = FALSE)
  
  # 1. Class imbalance & missingness audit
  print(prop.table(table(train_df$readmitted_30d)))
  
  # 2. Multivariate + uncertainty plot (HbA1c x change -> 30-day readmission rate)
  grouped_df <- group_by(train_df, A1Cresult, change)
  summary_df <- summarise(
    grouped_df,
    n_total = n(),
    n_yes = sum(readmitted_30d == "Yes"),
    rate = n_yes / n_total,
    se = sqrt(rate * (1 - rate) / n_total),
    ci_lo = pmax(0, rate - 1.96 * se),
    ci_hi = pmin(1, rate + 1.96 * se),
    .groups = "drop"
  )
  
  p_hba1c <- ggplot(summary_df, aes(x = A1Cresult, y = rate, color = change, group = change)) +
    geom_line(linewidth = 1, position = position_dodge(width = 0.3)) +
    geom_point(size = 3, position = position_dodge(width = 0.3)) +
    geom_errorbar(
      aes(ymin = ci_lo, ymax = ci_hi),
      width = 0.2,
      linewidth = 0.8,
      position = position_dodge(width = 0.3)
    ) +
    scale_y_continuous(labels = scales::percent_format(accuracy = 1)) +
    labs(
      title = "30-Day Readmission Rate by HbA1c and Medication Change",
      x = "HbA1c Result",
      y = "Readmission Rate",
      color = "Medication Change"
    ) +
    theme_minimal()
  
  ggsave(file.path(out_fig_dir, "fig_hba1c.png"), plot = p_hba1c, width = 8, height = 5, dpi = 300)
  
  # 3. Quick GLM diagnostics (deviance residuals, leverage, Cook's distance)
  diag_fit <- glm(
    readmitted_30d ~ A1Cresult + change + age + time_in_hospital + num_lab_procedures +
      number_inpatient + number_emergency + number_outpatient,
    data = train_df,
    family = binomial()
  )
  
  dev_res <- residuals(diag_fit, type = "deviance")
  hat_val <- hatvalues(diag_fit)
  cooks_d <- cooks.distance(diag_fit)
  
  high_inf <- which(abs(dev_res) > 3 | cooks_d > (4 / nrow(train_df)))
  message("Flagged high-influence training rows: ", length(high_inf), " out of " , nrow(train_dfe))
  
  return(list(fit = diag_fit, high_inf = high_inf, hat_val = hat_val, cooks_d = cooks_d))
}

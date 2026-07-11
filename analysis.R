# Australian electricity demand classification
# Extracted and reorganised from the self-contained analysis report.

required_packages <- c(
  "tidyverse", "caret", "nnet", "MASS", "class", "e1071",
  "rpart", "rpart.plot", "patchwork", "knitr"
)

missing_packages <- required_packages[
  !vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)
]

if (length(missing_packages) > 0) {
  stop(
    "Install missing packages before running: ",
    paste(missing_packages, collapse = ", ")
  )
}

suppressPackageStartupMessages({
  library(tidyverse)
  library(caret)
  library(nnet)
  library(MASS)
  library(class)
  library(e1071)
  library(rpart)
  library(rpart.plot)
  library(patchwork)
  library(knitr)
})

get_metrics <- function(predicted, actual, model_name) {
  actual <- factor(actual)
  predicted <- factor(predicted, levels = levels(actual))
  cm <- confusionMatrix(predicted, actual)
  by_class <- as.data.frame(cm$byClass)

  tibble(
    Model = model_name,
    Accuracy = unname(cm$overall["Accuracy"]),
    Precision = mean(by_class$`Pos Pred Value`, na.rm = TRUE),
    Recall = mean(by_class$Sensitivity, na.rm = TRUE),
    F1_Score = mean(by_class$F1, na.rm = TRUE)
  )
}


# ---- Analysis block 1 ----
demand <- read.csv("combined_demand.csv")

demand$INTERVAL_DATETIME <- as.POSIXct(
  demand$INTERVAL_DATETIME,
  format = "%Y-%m-%d %H:%M:%S"
)

demand$REGIONID <- as.factor(demand$REGIONID)
demand$OPERATIONAL_DEMAND <- as.numeric(demand$OPERATIONAL_DEMAND)


# ---- Analysis block 2 ----
summary_table <- demand %>%
  count(REGIONID) %>%
  bind_rows(
    tibble(
      REGIONID = "Total",
      n = sum(.$n)
    )
  )

kable(summary_table, caption = "Observations per Region")


# ---- Analysis block 3 ----
demand <- demand %>%
  mutate(
    HOUR = as.integer(format(INTERVAL_DATETIME, "%H")),
    DAY_OF_WEEK = weekdays(INTERVAL_DATETIME),
    DAY_OF_WEEK = factor(
      DAY_OF_WEEK,
      levels = c("Monday", "Tuesday", "Wednesday", "Thursday",
                 "Friday", "Saturday", "Sunday")
    )
  ) %>%
  group_by(REGIONID) %>%
  mutate(
    DEMAND_CLASS = cut(
      OPERATIONAL_DEMAND,
      breaks = quantile(OPERATIONAL_DEMAND, probs = c(0, 1/3, 2/3, 1), na.rm = TRUE),
      labels = c("Low", "Medium", "High"),
      include.lowest = TRUE
    )
  ) %>%
  ungroup()

demand$DEMAND_CLASS <- factor(
  demand$DEMAND_CLASS,
  levels = c("Low", "Medium", "High")
)

class_definition <- tibble(
  Demand_Class = c("Low", "Medium", "High"),
  Definition = c(
    "Bottom third of OPERATIONAL_DEMAND values within each region",
    "Middle third of OPERATIONAL_DEMAND values within each region",
    "Top third of OPERATIONAL_DEMAND values within each region"
  )
)

kable(class_definition, caption = "Definition of Demand Classes")


# ---- Analysis block 4 ----
class_table <- demand %>%
  count(DEMAND_CLASS) %>%
  mutate(Percentage = round(n / sum(n) * 100, 2))

kable(class_table, caption = "Distribution of Demand Classes")


# ---- Analysis block 5 ----
demand <- demand %>%
  group_by(REGIONID) %>%
  mutate(
    Q1 = quantile(OPERATIONAL_DEMAND, 0.25, na.rm = TRUE),
    Q3 = quantile(OPERATIONAL_DEMAND, 0.75, na.rm = TRUE),
    IQR_value = Q3 - Q1,
    is_outlier = OPERATIONAL_DEMAND < (Q1 - 1.5 * IQR_value) |
                 OPERATIONAL_DEMAND > (Q3 + 1.5 * IQR_value)
  ) %>%
  ungroup()

outlier_table <- demand %>%
  group_by(REGIONID) %>%
  summarise(
    Total = n(),
    Outliers = sum(is_outlier),
    Outlier_Rate = round(Outliers / Total * 100, 2),
    .groups = "drop"
  )

kable(outlier_table, caption = "Outliers by Region")


# ---- Analysis block 6 ----
ggplot(demand, aes(x = "", y = OPERATIONAL_DEMAND, fill = REGIONID)) +
  geom_boxplot(outlier.colour = "red", outlier.size = 1.2) +
  facet_wrap(~ REGIONID, scales = "free_y") +
  labs(
    title = "Operational Demand Distribution by Region",
    x = "",
    y = "Operational Demand (MW)"
  ) +
  theme_bw() +
  theme(
    axis.text.x = element_blank(),
    axis.ticks.x = element_blank(),
    legend.position = "none"
  )


# ---- Analysis block 7 ----
hour_summary <- demand %>%
  group_by(HOUR) %>%
  summarise(mean_demand = mean(OPERATIONAL_DEMAND), .groups = "drop")

ggplot(hour_summary, aes(x = HOUR, y = mean_demand)) +
  geom_line() +
  geom_point() +
  labs(
    title = "Average Operational Demand by Hour of Day",
    x = "Hour of Day",
    y = "Average Demand (MW)"
  ) +
  theme_bw()


# ---- Analysis block 8 ----
p1 <- ggplot(demand, aes(x = factor(HOUR), fill = DEMAND_CLASS)) +
  geom_bar(position = "fill") +
  labs(
    title = "By Hour of Day",
    x = "Hour",
    y = "Proportion",
    fill = "Demand Class"
  ) +
  theme_bw()

p2 <- ggplot(demand, aes(x = DAY_OF_WEEK, fill = DEMAND_CLASS)) +
  geom_bar(position = "fill") +
  labs(
    title = "By Day of Week",
    x = "Day",
    y = "Proportion",
    fill = "Demand Class"
  ) +
  theme_bw() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

p1 + p2 + plot_layout(guides = "collect") &
  theme(legend.position = "bottom")


# ---- Analysis block 9 ----
ggplot(demand, aes(x = REGIONID, fill = DEMAND_CLASS)) +
  geom_bar(position = "fill") +
  labs(
    title = "Demand Class Proportion by Region",
    x = "Region",
    y = "Proportion",
    fill = "Demand Class"
  ) +
  theme_bw()


# ---- Analysis block 10 ----
model_data <- demand %>%
  dplyr::select(DEMAND_CLASS, REGIONID, HOUR, DAY_OF_WEEK) %>%
  na.omit()

model_data$DEMAND_CLASS <- factor(model_data$DEMAND_CLASS, levels = c("Low", "Medium", "High"))
model_data$REGIONID <- as.factor(model_data$REGIONID)
model_data$DAY_OF_WEEK <- as.factor(model_data$DAY_OF_WEEK)

set.seed(5003)
train_index <- createDataPartition(model_data$DEMAND_CLASS, p = 0.8, list = FALSE)
train_data <- model_data[train_index, ]
test_data <- model_data[-train_index, ]


# ---- Analysis block 11 ----
log_model <- multinom(
  DEMAND_CLASS ~ REGIONID + HOUR + DAY_OF_WEEK,
  data = train_data,
  trace = FALSE
)

log_pred <- predict(log_model, newdata = test_data)
log_results <- get_metrics(log_pred, test_data$DEMAND_CLASS, "Logistic Regression")

kable(log_results, caption = "Logistic Regression Summary")


# ---- Analysis block 12 ----
set.seed(5003)
lda_control <- trainControl(method = "cv", number = 5)

lda_cv <- train(
  DEMAND_CLASS ~ REGIONID + HOUR + DAY_OF_WEEK,
  data = train_data,
  method = "lda",
  trControl = lda_control
)

lda_model <- lda(
  DEMAND_CLASS ~ REGIONID + HOUR + DAY_OF_WEEK,
  data = train_data
)

lda_pred <- predict(lda_model, newdata = test_data)$class
lda_results <- get_metrics(lda_pred, test_data$DEMAND_CLASS, "LDA")

kable(lda_results, caption = "LDA Summary")


# ---- Analysis block 13 ----
# Convert categorical predictors to numeric form for kNN
train_knn_data <- train_data %>%
  mutate(
    REGIONID = as.integer(factor(REGIONID)),
    DAY_OF_WEEK = as.integer(factor(
      DAY_OF_WEEK,
      levels = c("Monday", "Tuesday", "Wednesday", "Thursday",
                 "Friday", "Saturday", "Sunday")
    ))
  )

test_knn_data <- test_data %>%
  mutate(
    REGIONID = as.integer(factor(REGIONID, levels = levels(train_data$REGIONID))),
    DAY_OF_WEEK = as.integer(factor(
      DAY_OF_WEEK,
      levels = c("Monday", "Tuesday", "Wednesday", "Thursday",
                 "Friday", "Saturday", "Sunday")
    ))
  )

# Scale features using training set parameters
train_X <- scale(data.matrix(train_knn_data[, c("REGIONID", "HOUR", "DAY_OF_WEEK")]))
test_X <- scale(
  data.matrix(test_knn_data[, c("REGIONID", "HOUR", "DAY_OF_WEEK")]),
  center = attr(train_X, "scaled:center"),
  scale = attr(train_X, "scaled:scale")
)

train_y <- train_knn_data$DEMAND_CLASS
test_y <- test_knn_data$DEMAND_CLASS

# Select the best k from a set of odd values
k_values <- c(3, 5, 7, 9, 11, 15, 21)
k_acc <- sapply(k_values, function(k) {
  preds <- knn(train = train_X, test = train_X, cl = train_y, k = k)
  mean(preds == train_y)
})

k_results <- data.frame(k = k_values, Accuracy = round(k_acc, 4))
best_k <- k_values[which.max(k_acc)]

# Fit final kNN model using the selected k
knn_pred <- knn(
  train = train_X,
  test = test_X,
  cl = train_y,
  k = best_k
)

knn_results <- get_metrics(knn_pred, test_y, "kNN")

kable(knn_results, caption = "kNN Summary")


# ---- Analysis block 14 ----
set.seed(5003)
svm_model <- svm(
  DEMAND_CLASS ~ REGIONID + HOUR + DAY_OF_WEEK,
  data = train_data,
  kernel = "radial",
  scale = TRUE
)

svm_pred <- predict(svm_model, newdata = test_data)
svm_results <- get_metrics(svm_pred, test_data$DEMAND_CLASS, "SVM")

kable(svm_results, caption = "SVM Summary")


# ---- Analysis block 15 ----
set.seed(5003)
tree_control <- trainControl(method = "cv", number = 5)
cp_grid <- expand.grid(cp = seq(0.001, 0.05, by = 0.001))

# Tune complexity parameter using 5-fold cross-validation
tuned_tree <- train(
  DEMAND_CLASS ~ REGIONID + HOUR + DAY_OF_WEEK,
  data = train_data,
  method = "rpart",
  trControl = tree_control,
  tuneGrid = cp_grid,
  metric = "Accuracy"
)

best_cp <- tuned_tree$bestTune$cp

# Search for a suitable maxdepth using training data only
depth_results <- tibble(maxdepth = integer(), Accuracy = numeric())

for (d in 3:10) {
  temp_control <- trainControl(method = "cv", number = 5)
  
  temp_tree <- train(
    DEMAND_CLASS ~ REGIONID + HOUR + DAY_OF_WEEK,
    data = train_data,
    method = "rpart",
    trControl = temp_control,
    tuneGrid = expand.grid(cp = best_cp),
    control = rpart.control(maxdepth = d, minsplit = 20),
    metric = "Accuracy"
  )
  
  depth_results <- depth_results %>%
    add_row(
      maxdepth = d,
      Accuracy = max(temp_tree$results$Accuracy)
    )
}

best_depth <- depth_results$maxdepth[which.max(depth_results$Accuracy)]

# Fit final Decision Tree using tuned cp and maxdepth
final_tree <- rpart(
  DEMAND_CLASS ~ REGIONID + HOUR + DAY_OF_WEEK,
  data = train_data,
  method = "class",
  control = rpart.control(
    cp = best_cp,
    maxdepth = best_depth,
    minsplit = 20
  )
)

tree_pred <- predict(final_tree, newdata = test_data, type = "class")
tree_results <- get_metrics(tree_pred, test_data$DEMAND_CLASS, "Decision Tree")

kable(tree_results, caption = "Decision Tree Summary")


# ---- Analysis block 16 ----
# Simplified tree for readability and interpretation
display_tree <- rpart(
  DEMAND_CLASS ~ REGIONID + HOUR + DAY_OF_WEEK,
  data = train_data,
  method = "class",
  control = rpart.control(
    cp = 0.01,
    maxdepth = 4,
    minsplit = 50
  )
)

rpart.plot(
  display_tree,
  type = 3,
  extra = 104,
  fallen.leaves = TRUE,
  cex = 0.7,
  box.palette = "auto",
  main = "Simplified Decision Tree for Interpretation"
)


# Combine metrics before plotting the final comparison.
final_results <- bind_rows(
  log_results, lda_results, knn_results, svm_results, tree_results
)


# ---- Analysis block 17 ----
final_results_long <- final_results %>%
  pivot_longer(
    cols = c(Accuracy, Precision, Recall, F1_Score),
    names_to = "Metric",
    values_to = "Score"
  )

model_bar_plot <- ggplot(final_results_long, aes(x = Model, y = Score, fill = Metric)) +
  geom_col(position = position_dodge(width = 0.75), width = 0.65) +
  labs(
    title = "Model Performance Comparison",
    x = "Classification Model",
    y = "Score",
    fill = "Metric"
  ) +
  coord_cartesian(ylim = c(0, 1)) +
  theme_minimal(base_size = 13) +
  theme(
    plot.title = element_text(face = "bold", hjust = 0.5, size = 16),
    axis.text.x = element_text(angle = 25, hjust = 1),
    legend.position = "bottom",
    panel.grid.minor = element_blank()
  )

model_bar_plot


# ---- Analysis block 18 ----
best_model <- final_results %>%
  arrange(desc(F1_Score), desc(Accuracy)) %>%
  slice(1)

kable(best_model, caption = "Best Performing Model")

required_packages <- c(
  "tidyverse",
  "caret",
  "nnet",
  "MASS",
  "e1071",
  "rpart",
  "rpart.plot",
  "patchwork",
  "knitr"
)

missing_packages <- required_packages[
  !vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)
]

if (length(missing_packages) > 0) {
  install.packages(missing_packages)
} else {
  message("All required packages are already installed.")
}


## The contact matrix the model uses, by region, for one scenario (input to
## 0S10_Contact_Matrices). No simulation.
##
## 03_simulations saves p$m on the cluster only, so it is rebuilt here the way 03
## builds it: the stored 02 parameters and transform, for a posterior draw.
##
## Run each scenario in its own R process: sircovid caches the POLYMOD matrix by
## region name and ignores the population (CLAUDE.md, rule 5).
source("global_util.R")
sircovid:::clear_cache()

baselines <- readRDS("parameters/base.rds")
fits <- readRDS("data/severity_fits_parameters.rds")
transform_env <- new.env(parent = baseenv())
transform_env$assumptions <- assumptions
sys.source("parameters/transform.R", envir = transform_env)

regions <- sircovid::regions("england")
stopifnot(setequal(names(baselines), regions))
out <- lapply(setNames(regions, regions), function(region) {
  baseline <- baselines[[region]]
  transform_fun <- transform_env$make_transform(baseline)
  build <- function(row) {
    stages <- lapply(transform_fun(fits[[region]][row, ]), function(s) s$pars$m)
    ## the same matrix in every epoch
    stopifnot(vapply(stages, identical, logical(1), stages[[1]]))
    stages[[1]]
  }
  m <- build(1)
  ## and in every posterior draw, up to rounding
  stopifnot(isTRUE(all.equal(m, build(500), tolerance = 1e-12)),
            isTRUE(all.equal(m, build(1000), tolerance = 1e-12)))
  population <- if (population_assumptions == "rtm_baseline") {
    sircovid:::sircovid_population(region)
  } else {
    baseline$population
  }
  stopifnot(length(population) == 17, !anyNA(population))
  list(matrix = m, population = as.numeric(population))
})
saveRDS(out, "contact_matrices.rds")
sircovid:::clear_cache()

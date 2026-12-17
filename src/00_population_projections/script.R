library(readxl)
library(dplyr)
library(tidyr)

# Central estimates
###################
population <- read_excel("ONS_data_sheets/popprojsicb5yrmigcat2322based.xls", 
                         sheet = "Persons", skip = 3)
population <- population[,c("CODE", "AREA", "AGE GROUP", "2027", "2032", "2037", "2042","2047")]
population <- population %>% 
  filter(startsWith(CODE, "E4"))
population$`2047` <- as.numeric(population$`2047`)
population$`2042` <- as.numeric(population$`2042`)
population$`2037` <- as.numeric(population$`2037`)
population$`2032` <- as.numeric(population$`2032`)
population$`2027` <- as.numeric(population$`2027`)

population_long <- population %>%
  pivot_longer(
    cols = c(`2027`, `2032`, `2037`, `2042`, `2047`),
    names_to = "year",
    values_to = "population"
  ) %>%
  mutate(year = as.integer(year))

population_wide <- population_long %>%
  pivot_wider(
    id_cols = c(CODE, AREA, year),
    names_from = 'AGE GROUP',
    values_from = population
  )

## Cut "all ages"
population_wide$`All ages` <- NULL
## Combine last 3 into 80+:
population_wide$`80+` <- population_wide$`80-84` + population_wide$`85-89` + population_wide$`90+`
#Cut the originals
population_wide$`90+` <- NULL
population_wide$`85-89` <- NULL
population_wide$`80-84` <- NULL
population_wide$scenario <- "ONS_NHS_region_principal"

## Make region naming consistent:
region_map <- c(
  "London"                   = sircovid::regions("england")[2],
  "South East"               = sircovid::regions("england")[6],
  "South West"               = sircovid::regions("england")[7],
  "Midlands"                 = sircovid::regions("england")[3],
  "North East and Yorkshire" = sircovid::regions("england")[4],
  "East of England"          = sircovid::regions("england")[1],
  "North West"               = sircovid::regions("england")[5]
)

population_wide$AREA <- region_map[population_wide$AREA]
ONS_forecasts <- population_wide

#Load lookup table:
LTLA_to_NHS_region <- read.csv("ONS_data_sheets/LTLA_to_Region.csv")

# Low migration scenario:
###########################
population <- read_excel("ONS_data_sheets/popprojla5yrlow22based.xls", 
                         sheet = "Persons", skip = 3)
population <- population[,c("CODE", "AREA", "AGE GROUP", "2027", "2032", "2037", "2042","2047")]
#Filter out everything that doesn't start E0
population <- population %>% 
  filter(startsWith(CODE, "E0"))
population$`2047` <- as.numeric(population$`2047`)
population$`2042` <- as.numeric(population$`2042`)
population$`2037` <- as.numeric(population$`2037`)
population$`2032` <- as.numeric(population$`2032`)
population$`2027` <- as.numeric(population$`2027`)
#309 regions
regions_in_data_sheet <- unique(population$CODE)
regions_in_look_up <- unique(LTLA_to_NHS_region$LAD21CD)
if (any(!(regions_in_data_sheet %in% regions_in_look_up))) {
  stop("Error: region code in data sheet not found in lookup table")
}
if (any(!(regions_in_look_up %in% regions_in_data_sheet))) {
  stop("Error: region code in lookup table not accounted for in data")
}

# Convert from LTLA to nhs_region
population_region <- population %>%
  left_join(
    LTLA_to_NHS_region %>% select(LAD21CD, RGN21NM),
    by = c("CODE" = "LAD21CD")
  ) %>%
  # add a new column with the NHS region
  rename(NHS_region = RGN21NM) %>%
  # replace the AREA column with region where join succeeded
  mutate(AREA = coalesce(NHS_region, AREA))

#Check that all converted:
if (any(!(population_region$AREA == population_region$NHS_region))) {
  stop("Error: population AREA did not map.")
}

#Sum all region totals together
population_region$NHS_region <- NULL
population_region <- filter(population_region, `AGE GROUP` != "All ages")
sum_before_aggregate <- sum(population_region$`2047`)

population_agg <- population_region %>%
  group_by(AREA, `AGE GROUP`) %>%
  summarise(
    `2047` = sum(`2047`, na.rm = TRUE),
    `2042` = sum(`2042`, na.rm = TRUE),
    `2037` = sum(`2037`, na.rm = TRUE),
    `2032` = sum(`2032`, na.rm = TRUE),
    `2027` = sum(`2027`, na.rm = TRUE),
    .groups = "drop"
  )

sum_after_aggregate <- sum(population_agg$`2047`)

population_long <- population_agg %>%
  pivot_longer(
    cols = c(`2027`, `2032`, `2037`, `2042`, `2047`),
    names_to = "year",
    values_to = "population"
  ) %>%
  mutate(year = as.integer(year))

population_wide <- population_long %>%
  pivot_wider(
    id_cols = c(AREA, year),
    names_from = 'AGE GROUP',
    values_from = population
  )

## Combine last 3 into 80+:
population_wide$`80+` <- population_wide$`80-84` + population_wide$`85-89` + population_wide$`90+`
#Cut the originals
population_wide$`90+` <- NULL
population_wide$`85-89` <- NULL
population_wide$`80-84` <- NULL
population_wide$scenario <- "ONS_NHS_region_low_migration"
#set code
population_wide <- population_wide %>%
  left_join(
    ONS_forecasts %>%
      select(AREA, CODE) %>%
      distinct(),   # avoid duplicates
    by = "AREA"
  )

#Bind together
ONS_forecasts <- rbind(ONS_forecasts, population_wide)

######################################################
#High migration
population <- read_excel("ONS_data_sheets/popprojla5yrhigh2022based.xls", 
                         sheet = "Persons", skip = 3)
population <- population[,c("CODE", "AREA", "AGE GROUP", "2027", "2032", "2037", "2042","2047")]
#Filter out everything that doesn't start E0
population <- population %>% 
  filter(startsWith(CODE, "E0"))
population$`2047` <- as.numeric(population$`2047`)
population$`2042` <- as.numeric(population$`2042`)
population$`2037` <- as.numeric(population$`2037`)
population$`2032` <- as.numeric(population$`2032`)
population$`2027` <- as.numeric(population$`2027`)
#309 regions
regions_in_data_sheet <- unique(population$CODE)
regions_in_look_up <- unique(LTLA_to_NHS_region$LAD21CD)
if (any(!(regions_in_data_sheet %in% regions_in_look_up))) {
  stop("Error: region code in data sheet not found in lookup table")
}
if (any(!(regions_in_look_up %in% regions_in_data_sheet))) {
  stop("Error: region code in lookup table not accounted for in data")
}

# Convert from LTLA to nhs_region
population_region <- population %>%
  left_join(
    LTLA_to_NHS_region %>% select(LAD21CD, RGN21NM),
    by = c("CODE" = "LAD21CD")
  ) %>%
  # add a new column with the NHS region
  rename(NHS_region = RGN21NM) %>%
  # replace the AREA column with region where join succeeded
  mutate(AREA = coalesce(NHS_region, AREA))

#Check that all converted:
if (any(!(population_region$AREA == population_region$NHS_region))) {
  stop("Error: population AREA did not map.")
}

#Sum all region totals together
population_region$NHS_region <- NULL
population_region <- filter(population_region, `AGE GROUP` != "All ages")
sum_before_aggregate <- sum(population_region$`2047`)

population_agg <- population_region %>%
  group_by(AREA, `AGE GROUP`) %>%
  summarise(
    `2047` = sum(`2047`, na.rm = TRUE),
    `2042` = sum(`2042`, na.rm = TRUE),
    `2037` = sum(`2037`, na.rm = TRUE),
    `2032` = sum(`2032`, na.rm = TRUE),
    `2027` = sum(`2027`, na.rm = TRUE),
    .groups = "drop"
  )

sum_after_aggregate <- sum(population_agg$`2047`)

population_long <- population_agg %>%
  pivot_longer(
    cols = c(`2027`, `2032`, `2037`, `2042`, `2047`),
    names_to = "year",
    values_to = "population"
  ) %>%
  mutate(year = as.integer(year))

population_wide <- population_long %>%
  pivot_wider(
    id_cols = c(AREA, year),
    names_from = 'AGE GROUP',
    values_from = population
  )

## Combine last 3 into 80+:
population_wide$`80+` <- population_wide$`80-84` + population_wide$`85-89` + population_wide$`90+`
#Cut the originals
population_wide$`90+` <- NULL
population_wide$`85-89` <- NULL
population_wide$`80-84` <- NULL
population_wide$scenario <- "ONS_NHS_region_high_migration"
#set code
population_wide <- population_wide %>%
  left_join(
    ONS_forecasts %>%
      select(AREA, CODE) %>%
      distinct(),   # avoid duplicates
    by = "AREA"
  )

#Bind together
ONS_forecasts <- rbind(ONS_forecasts, population_wide)


######################################################
# Old- and young-age-structure variants (G1, G2)
## ONS publishes these for England only, not by region (the regional variants
## differ only in migration). The national ratio variant / migration category
## variant, by age band and year, is applied to every NHS region. The migration
## category variant is the denominator because it is what our regional central
## projection is ("ONS_NHS_region_principal"): the regions then sum to the
## published England variants.
##   ppu  migration category variant
##   lhl  old age structure: low fertility, high life expectancy, low migration
##   hlh  young age structure: high fertility, low life expectancy, high migration
age_cols <- c(paste0(seq(0, 75, 5), "-", seq(4, 79, 5)), "80+")
projection_years <- c(2027, 2032, 2037, 2042, 2047)

read_england_variant <- function(code, bands = age_cols) {
  x <- read_excel(sprintf("ONS_data_sheets/en_%s_machine_readable.xlsx", code),
                  sheet = "Population")
  ## single years of age, then "105 - 109" and "110 and over"
  age <- as.integer(sub("\\D.*$", "", trimws(x$Age)))
  stopifnot(!anyNA(age), setequal(x$Sex, c("Females", "Males")))
  band <- factor(bands[pmin(age %/% 5, length(bands) - 1) + 1], levels = bands)
  ## age band x year, both sexes
  sapply(setNames(projection_years, projection_years),
         function(y) tapply(as.numeric(x[[as.character(y)]]), band, sum))
}

england_central <- read_england_variant("ppu")
central <- filter(ONS_forecasts, scenario == "ONS_NHS_region_principal")
stopifnot(nrow(central) == 7 * length(projection_years))

## The regional central projection must be the same projection as "ppu"
for (y in projection_years) {
  regional_sum <- colSums(central[central$year == y, age_cols])
  stopifnot(all(abs(regional_sum / england_central[, as.character(y)] - 1) < 1e-4))
}

variants <- c(ONS_NHS_region_old_age = "lhl", ONS_NHS_region_young_age = "hlh")
for (v in names(variants)) {
  ratio <- read_england_variant(variants[[v]]) / england_central
  population_wide <- central
  population_wide[, age_cols] <-
    central[, age_cols] * t(ratio[age_cols, as.character(central$year)])
  population_wide$scenario <- v
  ONS_forecasts <- rbind(ONS_forecasts, population_wide)
}


######################################################
# Within-80+ age split, for the E1 severity reweighting
## The model has one 80+ group, so its fitted severity reflects the 2020 mix of
## 80-84/85-89/90+. E1 reweights it for the mix in a projected population. The
## projections hold the three bands separately (they are summed into 80+
## above); the 2020 reference comes from the ONS mid-2020 estimates.
split_bands <- c("80-84", "85-89", "90+")
## the same bands as age_cols, but with 80+ split into three
fine_age_cols <- c(age_cols[-length(age_cols)], split_bands)

## ONS mid-2020 population estimates, England regions, single years of age
mid_2020 <- read.csv("ONS_data_sheets/population_mid2020_80plus.csv")
mid_2020 <- mid_2020[mid_2020$C_AGE_NAME != "All Ages", ]
mid_2020$age <- suppressWarnings(as.integer(sub("Age ", "", mid_2020$C_AGE_NAME)))
mid_2020$age[mid_2020$C_AGE_NAME == "Aged 90+"] <- 90L
stopifnot(!anyNA(mid_2020$age), min(mid_2020$age) == 80)
mid_2020$band <- split_bands[pmin((mid_2020$age - 80) %/% 5, 2) + 1]
mid_2020$region <- LTLA_to_NHS_region$RGN21NM[
  match(mid_2020$GEOGRAPHY_CODE, LTLA_to_NHS_region$RGN21CD)]
stopifnot(!anyNA(mid_2020$region))
mid_2020 <- aggregate(OBS_VALUE ~ region + band, mid_2020, sum)
mid_2020 <- data.frame(scenario = "mid_2020", year = 2020L,
                       region = mid_2020$region, band = mid_2020$band,
                       population = mid_2020$OBS_VALUE)

## The same three bands from each projection, before they are summed into 80+
projected_80plus <- function(file, code_prefix, scenario) {
  x <- read_excel(file, sheet = "Persons", skip = 3)
  x <- x[startsWith(x$CODE, code_prefix) & x$`AGE GROUP` %in% split_bands, ]
  if (code_prefix == "E4") {
    x$region <- region_map[x$AREA]
  } else {
    x$region <- LTLA_to_NHS_region$RGN21NM[match(x$CODE, LTLA_to_NHS_region$LAD21CD)]
  }
  stopifnot(!anyNA(x$region))
  out <- lapply(projection_years, function(y) {
    agg <- aggregate(as.numeric(x[[as.character(y)]]) ~ x$region + x$`AGE GROUP`, FUN = sum)
    names(agg) <- c("region", "band", "population")
    data.frame(scenario = scenario, year = y, agg)
  })
  do.call(rbind, out)
}

ONS_80plus <- rbind(
  mid_2020,
  projected_80plus("ONS_data_sheets/popprojsicb5yrmigcat2322based.xls", "E4",
                   "ONS_NHS_region_principal"),
  projected_80plus("ONS_data_sheets/popprojla5yrlow22based.xls", "E0",
                   "ONS_NHS_region_low_migration"),
  projected_80plus("ONS_data_sheets/popprojla5yrhigh2022based.xls", "E0",
                   "ONS_NHS_region_high_migration"))

## The age-structure variants are a national ratio applied to the central
## projection (above), so the same ratio applies within the 80+ bands
england_central_fine <- read_england_variant("ppu", fine_age_cols)
for (v in names(variants)) {
  ratio <- read_england_variant(variants[[v]], fine_age_cols) / england_central_fine
  x <- ONS_80plus[ONS_80plus$scenario == "ONS_NHS_region_principal", ]
  x$population <- x$population *
    ratio[cbind(x$band, as.character(x$year))]
  x$scenario <- v
  ONS_80plus <- rbind(ONS_80plus, x)
}

## Must agree with the 80+ column of the main output
for (sc in unique(ONS_80plus$scenario[ONS_80plus$scenario != "mid_2020"])) {
  for (y in projection_years) {
    a <- ONS_80plus[ONS_80plus$scenario == sc & ONS_80plus$year == y, ]
    b <- ONS_forecasts[ONS_forecasts$scenario == sc & ONS_forecasts$year == y, ]
    stopifnot(abs(sum(a$population) / sum(b$`80+`) - 1) < 1e-8)
  }
}

rownames(ONS_80plus) <- NULL


## Output final dataframe
dir.create("outputs")
saveRDS(ONS_forecasts, "outputs/ONS_population_projections.rds")
saveRDS(ONS_80plus, "outputs/ONS_population_80plus.rds")

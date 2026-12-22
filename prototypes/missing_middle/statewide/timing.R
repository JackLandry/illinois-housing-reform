source("prototypes/completion_timing/timing_lib.R")

load_statewide_timing <- function(inputs) {
  timing <- inputs$completion_rates |>
    filter(.data$type %in% c("one", "small", "multi")) |>
    select(type, months, ever_completed)
  expected <- c("one", "small", "multi")
  if (!setequal(timing$type, expected) || nrow(timing) != length(expected) ||
      anyNA(timing$months) || anyNA(timing$ever_completed) ||
      any(timing$months < 0) || any(timing$ever_completed < 0 | timing$ever_completed > 1)) {
    stop("Shared completion inputs must include valid one, small, and multi rows.",
         call. = FALSE)
  }
  timing
}

project_completion_type <- function(project_size, timing_case) {
  switch(
    timing_case,
    standard_multi = "multi",
    small_building = if (project_size <= 4) "small" else "multi",
    duplex_townhouse = if (project_size == 2) "one" else "multi",
    stop("Unknown completion timing case: ", timing_case, call. = FALSE)
  )
}

completion_matrix <- function(schedule, building_type, timing, step = 0.01) {
  if (length(schedule) != 5 || any(schedule < 0) || any(schedule > 1)) {
    stop("The response schedule must contain five shares between zero and one.",
         call. = FALSE)
  }
  row <- timing |> filter(.data$type == building_type)
  if (nrow(row) != 1) {
    stop("Expected exactly one completion row for type ", building_type, ".",
         call. = FALSE)
  }
  purrr::map_dfr(seq_along(schedule), \(permit_year) {
    one_cohort <- rep(0, length(schedule))
    one_cohort[permit_year] <- schedule[permit_year]
    ramp_by_year(
      one_cohort,
      months = row$months,
      ever = row$ever_completed,
      step = step
    ) |>
      transmute(
        permit_year = permit_year,
        completion_year = .data$year,
        finished_per_full_pace = .data$finished
      )
  })
}

project_permit_accounting <- function(project_count, project_size, mechanism,
                                      site_type, demolition_share) {
  if (project_count < 0 || project_size < 2 || project_size > 6 ||
      demolition_share < 0 || demolition_share > 1) {
    stop("Invalid project accounting inputs.", call. = FALSE)
  }
  planned <- mechanism == "planned_switch"
  replacement <- mechanism == "additional_project" && site_type == "residential"
  gross_added <- project_count * project_size
  displaced <- if (planned) project_count else 0
  removals <- if (replacement) project_count * demolition_share else 0
  tibble(
    gross_permits_added = gross_added,
    baseline_permits_displaced = displaced,
    gross_permit_change = gross_added - displaced,
    incremental_removals = removals,
    net_permit_change = gross_added - displaced - removals
  )
}

project_completion_accounting <- function(new_units, new_completion_probability,
                                          forgone_units = 0,
                                          forgone_completion_probability = 0,
                                          removals = 0) {
  if (any(c(new_units, forgone_units, removals) < 0) ||
      any(c(new_completion_probability, forgone_completion_probability) < 0 |
            c(new_completion_probability, forgone_completion_probability) > 1)) {
    stop("Invalid project completion accounting inputs.", call. = FALSE)
  }
  new_completed <- new_units * new_completion_probability
  forgone_completed <- forgone_units * forgone_completion_probability
  tibble(
    new_completed_homes = new_completed,
    forgone_completions = forgone_completed,
    net_finished_homes = new_completed - forgone_completed - removals
  )
}

simulate_project_flows <- function(projects, inputs, params, timing) {
  schedule <- unlist(inputs$config$response$schedule, use.names = FALSE)
  builder_switch_multipliers <- unlist(
    inputs$config$response$builder_switch_multipliers,
    use.names = FALSE
  )
  if (length(schedule) != inputs$config$baseline$years ||
      any(schedule < 0) || any(schedule > 1)) {
    stop("The configured response schedule is invalid.", call. = FALSE)
  }
  if (length(builder_switch_multipliers) != length(schedule) ||
      any(!is.finite(builder_switch_multipliers)) ||
      any(builder_switch_multipliers < 0)) {
    stop("The configured builder-switch ramp is invalid.", call. = FALSE)
  }
  one_matrix <- completion_matrix(schedule, "one", timing)
  if (nrow(projects) == 0) {
    years <- inputs$config$baseline$start_year +
      seq_len(inputs$config$baseline$years) - 1
    return(list(
      annual_flows = tibble(
        market = character(), site_type = character(), mechanism = character(),
        project_size = integer(), permit_year = integer(), calendar_year = integer(),
        reporting_region = character(), source = character(),
        full_pace_projects_per_year = numeric(), ramp_share = numeric(),
        builder_switch_share = numeric(),
        projects_permit_year = numeric(), gross_permits_added = numeric(),
        baseline_permits_displaced = numeric(), gross_permit_change = numeric(),
        incremental_removals = numeric(), net_permit_change = numeric(),
        new_completions_by_2031 = numeric(), forgone_completions_by_2031 = numeric(),
        net_finished_homes_by_2031 = numeric()
      ),
      completion_by_year = tibble(
        market = character(), site_type = character(), mechanism = character(),
        project_size = integer(), permit_year = integer(), completion_year = integer(),
        new_completed_homes = numeric(), forgone_completions = numeric(),
        demolitions = numeric(),
        net_stock_change_before_permit_year_removals = numeric()
      ),
      annual_completions = tibble(
        year = years, new_completed_homes = 0, forgone_completions = 0,
        demolitions = 0, net_stock_change = 0
      )
    ))
  }
  project_types <- projects |>
    distinct(.data$project_size) |>
    pull(.data$project_size) |>
    purrr::map_chr(\(size) project_completion_type(size, params$timing_case)) |>
    unique()
  builder_switch_start_share <- if ("builder_switch_start_share" %in% names(projects)) {
    projects$builder_switch_start_share
  } else {
    rep(NA_real_, nrow(projects))
  }
  if (any(!is.na(builder_switch_start_share) &
          (builder_switch_start_share < 0 | builder_switch_start_share > 1))) {
    stop("Builder-switch starting shares must be between zero and one.",
         call. = FALSE)
  }
  completion_matrices <- purrr::map_dfr(
    project_types,
    \(type) completion_matrix(schedule, type, timing) |>
      mutate(project_type = type)
  )
  project_years <- projects |>
    mutate(
      project_id = row_number(),
      builder_switch_start_share = .env$builder_switch_start_share,
      project_type = purrr::map_chr(
        .data$project_size,
        \(size) project_completion_type(size, params$timing_case)
      )
    ) |>
    tidyr::crossing(permit_year = seq_along(schedule)) |>
    mutate(
      calendar_year = inputs$config$baseline$start_year + .data$permit_year - 1,
      ramp_share = schedule[.data$permit_year],
      builder_switch_share = if_else(
        is.na(.data$builder_switch_start_share),
        NA_real_,
        pmin(
          1,
          .data$builder_switch_start_share *
            builder_switch_multipliers[.data$permit_year]
        )
      ),
      builder_switch_scale = if_else(
        is.na(.data$builder_switch_start_share),
        1,
        .data$builder_switch_share /
          pmax(.data$builder_switch_start_share, .Machine$double.eps)
      ),
      projects_permit_year = .data$annual_projects_full_pace *
        .data$ramp_share * .data$builder_switch_scale
    )
  completion_detail <- project_years |>
    left_join(
      completion_matrices,
      by = c("project_type", "permit_year"),
      relationship = "many-to-many"
    ) |>
    left_join(
      one_matrix |>
        select(permit_year, completion_year,
               one_finished_per_full_pace = finished_per_full_pace),
      by = c("permit_year", "completion_year")
    ) |>
    mutate(
      new_completed_homes = .data$annual_projects_full_pace *
        .data$builder_switch_scale *
        .data$project_size * .data$finished_per_full_pace,
      forgone_completions = if_else(
        .data$mechanism == "planned_switch",
        .data$annual_projects_full_pace * .data$builder_switch_scale *
          .data$one_finished_per_full_pace,
        0
      ),
      demolitions = if (params$demolition_timing == "completion_year") {
        .data$annual_projects_full_pace * .data$builder_switch_scale *
          .data$finished_per_full_pace *
          .data$demolition_share
      } else {
        0
      },
      net_stock_change_before_permit_year_removals =
        .data$new_completed_homes - .data$forgone_completions -
        .data$demolitions
    )
  completion_by_year <- completion_detail |>
    transmute(
      market = .data$market,
      site_type = .data$site_type,
      mechanism = .data$mechanism,
      project_size = .data$project_size,
      permit_year = .data$permit_year,
      completion_year = .data$completion_year,
      new_completed_homes = .data$new_completed_homes,
      forgone_completions = .data$forgone_completions,
      demolitions = .data$demolitions,
      net_stock_change_before_permit_year_removals =
        .data$net_stock_change_before_permit_year_removals
    )
  completion_totals <- completion_detail |>
    summarise(
      new_completions_by_2031 = sum(.data$new_completed_homes),
      forgone_completions_by_2031 = sum(.data$forgone_completions),
      completion_year_removals = sum(.data$demolitions),
      .by = c(project_id, permit_year)
    )
  annual_flows <- project_years |>
    left_join(completion_totals, by = c("project_id", "permit_year")) |>
    mutate(
      gross_permits_added = .data$projects_permit_year * .data$project_size,
      baseline_permits_displaced = if_else(
        .data$mechanism == "planned_switch",
        .data$projects_permit_year,
        0
      ),
      gross_permit_change =
        .data$gross_permits_added - .data$baseline_permits_displaced,
      incremental_removals = if (params$demolition_timing == "permit_year") {
        .data$projects_permit_year * .data$demolition_share
      } else {
        .data$completion_year_removals
      },
      net_permit_change = .data$gross_permit_change - .data$incremental_removals,
      net_finished_homes_by_2031 = .data$new_completions_by_2031 -
        .data$forgone_completions_by_2031 - .data$incremental_removals
    ) |>
    select(
      market, site_type, mechanism, project_size, permit_year, calendar_year,
      reporting_region, source,
      full_pace_projects_per_year = annual_projects_full_pace,
      ramp_share, builder_switch_share, projects_permit_year, gross_permits_added,
      baseline_permits_displaced, gross_permit_change, incremental_removals,
      net_permit_change, new_completions_by_2031,
      forgone_completions_by_2031, net_finished_homes_by_2031
    )
  if (any(annual_flows$builder_switch_share > 1, na.rm = TRUE) ||
      any(annual_flows$builder_switch_share < 0, na.rm = TRUE)) {
    stop("Annual builder-switch shares must be between zero and one.",
         call. = FALSE)
  }
  if (any(annual_flows$net_permit_change >
          annual_flows$gross_permits_added + 1e-8) ||
      any(annual_flows$incremental_removals < 0) ||
      any(completion_by_year$new_completed_homes < 0)) {
    stop("Project accounting generated an invalid flow.", call. = FALSE)
  }

  permit_year_removals <- if (params$demolition_timing == "permit_year") {
    annual_flows |>
      summarise(
        demolitions = sum(.data$incremental_removals),
        .by = calendar_year
      ) |>
      rename(year = calendar_year)
  } else {
    tibble(year = integer(), demolitions = numeric())
  }
  completion_annual <- completion_by_year |>
    summarise(
      new_completed_homes = sum(.data$new_completed_homes),
      forgone_completions = sum(.data$forgone_completions),
      demolitions_at_completion = sum(.data$demolitions),
      .by = completion_year
    ) |>
    transmute(
      year = inputs$config$baseline$start_year + .data$completion_year - 1,
      new_completed_homes = .data$new_completed_homes,
      forgone_completions = .data$forgone_completions,
      demolitions = .data$demolitions_at_completion
    ) |>
    full_join(permit_year_removals, by = "year", suffix = c("", "_permit")) |>
    mutate(
      across(c(new_completed_homes, forgone_completions, demolitions),
             \(value) coalesce(value, 0)),
      demolitions = .data$demolitions + coalesce(.data$demolitions_permit, 0),
      net_stock_change = .data$new_completed_homes - .data$forgone_completions -
        .data$demolitions
    ) |>
    select(-demolitions_permit) |>
    arrange(.data$year)

  list(
    annual_flows = annual_flows,
    completion_by_year = completion_by_year,
    annual_completions = completion_annual
  )
}

summarize_project_flows <- function(simulation, inputs) {
  annual <- simulation$annual_flows
  additional_net_permits <- sum(annual$net_permit_change)
  additional_net_finished <- sum(annual$net_finished_homes_by_2031)
  baseline <- inputs$config$baseline
  tibble(
    gross_permits_added = sum(annual$gross_permits_added),
    baseline_permits_displaced = sum(annual$baseline_permits_displaced),
    incremental_removals = sum(annual$incremental_removals),
    net_permit_change = additional_net_permits,
    new_completions = sum(annual$new_completions_by_2031),
    forgone_completions = sum(annual$forgone_completions_by_2031),
    net_finished_change = additional_net_finished,
    baseline_net_finished = baseline$net_finished,
    scenario_net_finished = baseline$net_finished + additional_net_finished,
    net_finished_change_pct = 100 * additional_net_finished / baseline$net_finished
  )
}

run_project_case <- function(inputs, params, timing) {
  projects <- build_project_flows(inputs, params)
  simulation <- simulate_project_flows(projects, inputs, params, timing)
  summary <- summarize_project_flows(simulation, inputs)
  list(projects = projects, simulation = simulation, summary = summary)
}

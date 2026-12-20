#' @include mcp-utils_screen_config.R
#' @include data_model-utils_data_model.R
#'
NULL

#' get screening tasks batches mcp
#'
#' @export
get_screening_tasks_batches_mcp <- function(task_id,
                                            batch_list_json_path){

  get_screening_tasks_batches(task_id = task_id,
                              batch_list_json_path = batch_list_json_path,
                              screening_config_path = getOption("JuJu.screening_config_path"),
                              task_config_path = getOption("JuJu.task_config_path"))

}

#' get screening tasks batches
#'
get_screening_tasks_batches <- function(task_id,
                                        batch_list_json_path,
                                        screening_config_path,
                                        task_config_path){

  tryCatch(
    expr = {

      validate_task_id_and_batch_id(task_id = task_id,
                                    batch_list_json = batch_list_json_path)

      dt_cfg <- get_screening_config(screening_config_path)
      tsk_cfg <- get_screening_tasks(config_path = task_config_path,
                                     task_id)
      batch_size <- dt_cfg$batch_size

      database <- DataBaseJuJu(dbname = dt_cfg$dbname,
                               host = dt_cfg$host,
                               user = dt_cfg$user,
                               port = dt_cfg$port)

      batches <- read_table_JuJu(database = database,
                                 table_name = tsk_cfg$table_information$table_name,
                                 schema = "literatureJuJu") |>
        dplyr::filter(!is.na(abstract)) |>
        generate_screening_batches(batch_size = batch_size)

      jsonlite::write_json(list(
        "task_id" = task_id,
        "table_name" = tsk_cfg$table_information$table_name,
        "batch" = batches
      ),
      path=batch_list_json_path,
      pretty=TRUE,
      auto_unbox=TRUE)

      return(list(
        "batch_list_json_path" = batch_list_json_path
      ))

    },
    error = function(e){

      list(
        success = FALSE,
        message = conditionMessage(e)
      )

    }
  )

}

#' get screening records mcp
#'
#' @export
get_screening_records_mcp <- function(task_id,
                                      batch_list_json,
                                      batch_id){

  get_screening_records(task_id = task_id,
                        batch_list_json = batch_list_json,
                        batch_id = batch_id,
                        screening_config_path = getOption("JuJu.screening_config_path"),
                        task_config_path = getOption("JuJu.task_config_path"))

}

#' get screening records
#'
get_screening_records <- function(task_id,
                                  batch_list_json,
                                  batch_id,
                                  screening_config_path,
                                  task_config_path){

  tryCatch(
    expr = {

      batch <- validate_task_id_and_batch_id(task_id = task_id,
                                             batch_id = batch_id,
                                             batch_list_json = batch_list_json)

      dt_cfg <- get_screening_config(screening_config_path)
      tsk_cfg <- get_screening_tasks(task_config_path,
                                     task_id)

      database <- DataBaseJuJu(dbname = dt_cfg$dbname,
                               host = dt_cfg$host,
                               user = dt_cfg$user,
                               port = dt_cfg$port)

      screen_table <- read_table_JuJu(database = database,
                                      table_name = tsk_cfg$table_information$table_name,
                                      schema = "literatureJuJu") |>
        dplyr::filter(id %in% batch) |>
        dplyr::filter(!is.na(abstract)) |>
        transfer_data_flag_number_to_character() |>
        generate_literature_records()

      results <- list(
        "task_id" = task_id,
        "table_name" = tsk_cfg$table_information$table_name,
        "batch_id" = batch_id,
        "criteria" = list(
          "inclusion" = tsk_cfg$screen_criteria$inclusion,
          "exclusion" = tsk_cfg$screen_criteria$exclusion
        ),
        "records" = screen_table
      )

      return(results)

    },
    error = function(e){

      list(
        success = FALSE,
        message = conditionMessage(e)
      )

    }
  )

}

# screening_results structure

# jsonlite::write_json(
#   list(
#
#   task_id = "task_1",
#   table_name = "HBOC_art_(scopus)",
#   batch = "batch_1",
#   screen_results = list(
#     "literature2" = list(
#       doi = "10.1590/1678-4685-GMB-2025-0063",
#       screen_flag_ai = "Selected",
#       literature_type = "Cohort Study",
#       screening_reason_ai = "test"
#     )
#   )
#
# ),
# path=r"(C:\Users\91085\Desktop\test.json)",
# pretty=TRUE,
# auto_unbox=TRUE)

#' submit screening records mcp
#'
#' @export
submit_screening_records_mcp <- function(task_id,
                                         screening_results_json){

  submit_screening_records(task_id = task_id,
                           screening_results_json = screening_results_json,
                           screening_config_path = getOption("JuJu.screening_config_path"),
                           task_config_path = getOption("JuJu.task_config_path"))

}

#' submit screening records
#'
submit_screening_records <- function(task_id,
                                     screening_results_json,
                                     screening_config_path,
                                     task_config_path){

  tryCatch(
    expr = {
      screen_results <-  validate_screening_results_json(screening_results_json = screening_results_json,
                                                         task_id = task_id)

      dt_cfg <- get_screening_config(screening_config_path)
      tsk_cfg <- get_screening_tasks(task_config_path,
                                     task_id)

      database <- DataBaseJuJu(dbname = dt_cfg$dbname,
                               host = dt_cfg$host,
                               user = dt_cfg$user,
                               port = dt_cfg$port)

      res_df <- transfer_screen_results_to_dataframe(screen_results$screen_results) |>
        transfer_data_flag_character_to_number()

      res_df <- tryCatch(
        expr = {

          res_df$screen_flag_ai <- res_df$screen_flag_ai |>
            unlist() |>
            as.integer()

          res_df$literature_type <- res_df$literature_type |>
            unlist() |>
            as.integer()

          res_df

        },
        error = function(e){
          list(
            submit_status = "fail",
            error_message = conditionMessage(e)
          )
        }
      )

      submit_results <- lapply(seq(nrow(res_df)),
             function(r){

               df <- res_df[r,]

               submit_results <- list(
                 list()
               ) |>
                 setNames(df$doi)

               submit_results[[df$doi]] <- list("screen_flag_ai" = list(),
                                                "literature_type" = list(),
                                                "screening_reason_ai" = list())

               submit_results <- tryCatch(
                 expr = {
                   update_literature_table(database = database,
                                           doi = df$doi,
                                           aim_col = "screen_flag_ai",
                                           value = df$screen_flag_ai)

                   submit_results[[df$doi]][["screen_flag_ai"]]<- list(
                     submit_content = df$screen_flag_ai,
                     submit_status = "success"
                   )

                   submit_results

                 },
                 error = function(e){

                   submit_results[[df$doi]][["screen_flag_ai"]] <- list(
                     submit_content = df$screen_flag_ai,
                     submit_status = "fail",
                     error_message = conditionMessage(e)
                   )

                   return(submit_results)

                 }
               )

               submit_results <- tryCatch(
                 expr = {
                   update_literature_table(database = database,
                                           doi = df$doi,
                                           aim_col = "literature_type",
                                           value = df$literature_type)

                   submit_results[[df$doi]][["literature_type"]] <- list(
                     submit_content = df$literature_type,
                     submit_status = "success"
                   )

                   submit_results

                 },
                 error = function(e){

                   submit_results[[df$doi]][["literature_type"]] <- list(
                     submit_content = df$literature_type,
                     submit_status = "fail",
                     error_message = conditionMessage(e)
                   )

                   return(submit_results)

                 }
               )

               submit_results <- tryCatch(
                 expr = {
                   update_screen_table(database = database,
                                       table_name = tsk_cfg$table_information$table_name,
                                       doi = df$doi,
                                       aim_col = "screening_reason_ai",
                                       value = df$screening_reason_ai)

                   submit_results[[df$doi]][["screening_reason_ai"]] <- list(
                     submit_content = df$screening_reason_ai,
                     submit_status = "success"
                   )

                   submit_results

                 },
                 error = function(e){

                   submit_results[[df$doi]][["screening_reason_ai"]] <- list(
                     submit_content = df$screening_reason_ai,
                     submit_status = "fail",
                     error_message = conditionMessage(e)
                   )

                   return(submit_results)

                 }
               )

               return(submit_results)

             }) |>
        unlist(recursive = FALSE)

    },
    error = function(e){
      list(
        success = FALSE,
        message = conditionMessage(e)
      )
    }
  )

}

#' add screening tasks mcp
#'
#' @export
add_screening_tasks_mcp <- function(table_name,
                                    topic_json,
                                    inclusion_json,
                                    exclusion_json=NULL){

  task_config_path <- getOption("JuJu.task_config_path")

  tryCatch(
    expr = {

      inclusion <- jsonlite::fromJSON(
        inclusion_json,
        simplifyVector = FALSE
      )

      topic <- jsonlite::fromJSON(
        topic_json,
        simplifyVector = FALSE
      )

      if (is.null(exclusion_json)) {

        exclusion <- list()

      } else {
        exclusion <- jsonlite::fromJSON(
          exclusion_json,
          simplifyVector = FALSE
        )
      }

      validate_tasks_generation_params(
        config_path = task_config_path,
        table_name = table_name,
        topic = topic,
        inclusion = inclusion,
        exclusion = exclusion
      )

      add_screening_tasks(config_path = task_config_path,
                          table_name = table_name,
                          topic = topic,
                          inclusion = inclusion,
                          exclusion = exclusion)

      return(
        list(
          success = "TRUE"
        )
      )

    },
    error = function(e){
      list(
        success = FALSE,
        message = conditionMessage(e)
      )
    }
  )

}

#' generate literature records
#'
generate_literature_records <- function(literature_table){

  records <- lapply(seq(nrow(literature_table)),
                    function(r){

                      rd <- literature_table[r,]

                      return(list(
                        "doi" = rd$doi,
                        "title" = rd$title,
                        "abstract" = rd$abstract,
                        "screen_flag_ai" = rd$screen_flag_ai,
                        "literature_type" = rd$literature_type
                      ))

                    }) |>
    setNames(paste0("literature",unlist(literature_table$id)))

  return(records)

}

#' transfer screen results to dataframe
#'
transfer_screen_results_to_dataframe <- function(screen_results){

  do.call(rbind,
          lapply(names(screen_results),
                 function(id) {
                   data.frame(
                     id  = as.integer(sub("^literature", "", id)),
                     doi = screen_results[[id]]$doi,
                     screen_flag_ai = screen_results[[id]]$screen_flag_ai,
                     literature_type = screen_results[[id]]$literature_type,
                     screening_reason_ai = screen_results[[id]]$screening_reason_ai,
                     stringsAsFactors = FALSE
                     )
                   }
                 )
          )

}

#' verify task_id and batch_id
#'
validate_task_id_and_batch_id <- function(task_id,
                                          batch_list_json,
                                          batch_id=NULL){

  # verify task_id
  if (!is.character(task_id) ||
      length(task_id) != 1L ||
      is.na(task_id) ||
      !nzchar(task_id) ||
      !grepl("^task_[1-9][0-9]*$", task_id)) {
    stop(
      "`task_id` must be a non-empty character string of length 1 and follow the format 'task_num', e.g. 'task_1'.",
      call. = FALSE
    )
  }

  # verify batch_list_json
  if (!is.character(batch_list_json) ||
      length(batch_list_json) != 1L ||
      is.na(batch_list_json) ||
      !nzchar(batch_list_json)) {
    stop("batch_list_json must be a non-empty character string.",
         call. = FALSE)
  }

  if (!grepl("\\.json$", batch_list_json, ignore.case = TRUE)) {
    stop("batch_list_json must have a .json extension.",
         call. = FALSE)
  }

  if (!is.null(batch_id)) {

    # verify if the batch_list_json exist
    if (!file.exists(batch_list_json) ||
        dir.exists(batch_list_json)) {
      stop(
        "The specified JSON file does not exist.",
        call. = FALSE
      )
    }

    # verify batch_id
    if (!is.character(batch_id) ||
        length(batch_id) != 1L ||
        is.na(batch_id) ||
        !nzchar(batch_id) ||
        !grepl("^batch_[1-9][0-9]*$", batch_id)) {
      stop(
        "`batch_id` must be a non-empty character string of length 1 and follow the format 'batch_num', e.g. 'batch_1'.",
        call. = FALSE
      )
    }

    # read json file
    batch_list <- tryCatch(
      {
        batch_list <- jsonlite::read_json(
          batch_list_json,
          simplifyVector = TRUE
        )

        batches <- lapply(batch_list$batch, function(batch){
          as.integer(batch)
        }) |>
          setNames(names(batch_list$batch))

        batch_list$batch <- batches

        return(batch_list$batch[[batch_id]])

      },
      error = function(e) {
        stop(
          paste("Invalid JSON file:", conditionMessage(e)),
          call. = FALSE
        )
      }
    )

    return(batch_list)

  }else {
    invisible(NULL)
  }

}

#' verify screening results json file
#'
validate_screening_results_json <- function(screening_results_json,
                                            task_id){

  # vetify screening_results_json's type
  if (!is.character(screening_results_json) ||
      length(screening_results_json) != 1L ||
      is.na(screening_results_json) ||
      !nzchar(screening_results_json)) {
    stop(
      "`screening_results_json` must be a non-empty character string of length 1.",
      call. = FALSE
    )
  }

  # verify the the json file
  if (!grepl("\\.json$", screening_results_json,
             ignore.case = TRUE)) {
    stop(
      "`screening_results_json` must have a .json extension.",
      call. = FALSE
    )
  }

  if (!file.exists(screening_results_json) ||
      dir.exists(screening_results_json)) {
    stop(
      "The specified JSON file does not exist.",
      call. = FALSE
    )
  }

  if (file.access(screening_results_json, mode = 4) != 0L) {
    stop(
      "The specified JSON file is not readable.",
      call. = FALSE
    )
  }

  # read json file
  screen_results <- tryCatch(
    jsonlite::read_json(
      screening_results_json,
      simplifyVector = FALSE
    ),
    error = function(e) {
      stop(
        paste("Invalid JSON file:", conditionMessage(e)),
        call. = FALSE
      )
    }
  )

  # verify json structure
  required_fields <- c(
    "task_id",
    "table_name",
    "batch",
    "screen_results"
  )

  if (!is.list(screen_results) ||
      !all(required_fields %in% names(screen_results))) {
    stop(
      "JSON must contain: task_id, table_name,batch and screen_results.",
      call. = FALSE
    )
  }

  # verify task_id
  if (!is.character(screen_results$task_id) ||
      length(screen_results$task_id) != 1L ||
      is.na(screen_results$task_id) ||
      !identical(screen_results$task_id, task_id)) {
    stop(
      "JSON task_id does not match the submitted task_id.",
      call. = FALSE
    )
  }

  # verify table_name
  if (!is.character(screen_results$table_name) ||
      length(screen_results$table_name) != 1L ||
      is.na(screen_results$table_name) ||
      !nzchar(screen_results$table_name)) {
    stop(
      "JSON table_name must be a non-empty character string.",
      call. = FALSE
    )
  }

  # verify batch
  if (!is.character(screen_results$batch) ||
      length(screen_results$batch) != 1L ||
      is.na(screen_results$batch) ||
      !nzchar(screen_results$batch) ||
      !grepl("^batch_[1-9][0-9]*$", screen_results$batch)) {
    stop(
      "`batch_id` must be a non-empty character string of length 1 and follow the format 'batch_num', e.g. 'batch_1'.",
      call. = FALSE
    )
  }

  # verify json structure
  results <- screen_results$screen_results

  if (!is.list(results) ||
      length(results) == 0L ||
      is.null(names(results)) ||
      anyNA(names(results)) ||
      any(!nzchar(names(results))) ||
      anyDuplicated(names(results))) {
    stop(
      "`screen_results` must be a non-empty named list with unique record names.",
      call. = FALSE
    )
  }

  required_record_fields <- c(
    "doi",
    "screen_flag_ai",
    "literature_type",
    "screening_reason_ai"
  )

  required_screen_flag_ai <- c("Not screened",
                               "Selected",
                               "Excluded",
                               "Unknown or uncertain")

  required_literature_type <- c("Not classified",
                                "Guideline / Consensus",
                                "Randomized Controlled Trial (RCT)",
                                "Cohort Study",
                                "Real-World Study",
                                "Case-Control Study",
                                "Case Report / Case Series",
                                "Basic Experimental Study",
                                "Narrative Review",
                                "Systematic Review / Meta-analysis",
                                "Bioinformatics Study")

  for (i in seq_along(results)) {

    record <- results[[i]]

    if (!is.list(record) ||
        !all(required_record_fields %in% names(record))) {
      stop(
        sprintf(
          "Record '%s' must contain doi, screen_flag_ai, literature_type and screening_reason_ai.",
          names(results)[i]
        ),
        call. = FALSE
      )
    }

    if (
      length(record$screen_flag_ai) != 1L ||
      is.na(record$screen_flag_ai) ||
      !record$screen_flag_ai %in% required_screen_flag_ai
    ) {
      stop(sprintf("Invalid screen_flag_ai for DOI '%s'.", doi))
    }

    if (
      length(record$literature_type) != 1L ||
      is.na(record$literature_type) ||
      !record$literature_type %in% required_literature_type
    ) {
      stop(sprintf("Invalid literature_type for DOI '%s'.", doi))
    }

    for (field in required_record_fields) {

      value <- record[[field]]

      if (!is.character(value) ||
          length(value) != 1L ||
          is.na(value) ||
          !nzchar(value)) {
        stop(
          sprintf(
            "Record '%s': '%s' must be a non-empty character string of length 1.",
            names(results)[i],
            field
          ),
          call. = FALSE
        )
      }
    }
  }

  invisible(screen_results)

}

#' generate screening batches
generate_screening_batches <- function(screen_table,
                                       batch_size){

  n <- nrow(screen_table)
  batch_id <- ceiling(seq_len(n) / batch_size)

  batches <- split(screen_table, batch_id) |>
    lapply(
      function(batch_table){
        batch_table$id |>
          unlist() |>
          as.integer()
      }
    ) |>
    setNames(paste0("batch_",unique(batch_id)))

  return(batches)

}


#' verify tasks generation params
#'
validate_tasks_generation_params <- function(
    config_path,
    table_name,
    topic,
    inclusion,
    exclusion
) {

  # 1. Validate config_path
  if (
    !is.character(config_path) ||
    length(config_path) != 1L ||
    is.na(config_path) ||
    !nzchar(trimws(config_path))
  ) {
    stop(
      "'config_path' must be a non-empty character string.",
      call. = FALSE
    )
  }

  if (!grepl("\\.json$", config_path, ignore.case = TRUE)) {
    stop(
      "'config_path' must be a JSON file.",
      call. = FALSE
    )
  }

  # 2. Validate table_name
  if (
    !is.character(table_name) ||
    length(table_name) != 1L ||
    is.na(table_name) ||
    !nzchar(trimws(table_name))
  ) {
    stop(
      "'table_name' must be a non-empty character string.",
      call. = FALSE
    )
  }

  # 3. Validate topic, inclusion and exclusion
  validate_text_list <- function(x, param_name,
                                 allow_empty = FALSE) {

    if (!is.list(x)) {
      stop(
        sprintf("'%s' must be a list.", param_name),
        call. = FALSE
      )
    }

    if (length(x) == 0L) {

      if (!allow_empty) {
        stop(
          sprintf("'%s' must contain at least one item.", param_name),
          call. = FALSE
        )
      }

      return(invisible(TRUE))
    }

    # Validate names
    item_names <- names(x)

    if (
      is.null(item_names) ||
      anyNA(item_names) ||
      any(!nzchar(item_names)) ||
      anyDuplicated(item_names)
    ) {
      stop(
        sprintf(
          "All elements in '%s' must have unique, non-empty names.",
          param_name
        ),
        call. = FALSE
      )
    }

    # Validate consecutive numeric names
    if (
      !all(grepl("^[1-9][0-9]*$", item_names)) ||
      !identical(
        sort(as.integer(item_names)),
        seq_len(length(x))
      )
    ) {
      stop(
        sprintf(
          "The names of '%s' must be consecutive numeric strings starting from '1'.",
          param_name
        ),
        call. = FALSE
      )
    }

    # Validate values
    valid_values <- vapply(
      x,
      function(value) {
        is.character(value) &&
          length(value) == 1L &&
          !is.na(value) &&
          nzchar(trimws(value))
      },
      logical(1)
    )

    if (!all(valid_values)) {
      stop(
        sprintf(
          "Every element in '%s' must be a non-empty character string.",
          param_name
        ),
        call. = FALSE
      )
    }

    invisible(TRUE)
  }

  validate_text_list(topic, "topic")
  validate_text_list(inclusion, "inclusion")
  validate_text_list(
    exclusion,
    "exclusion",
    allow_empty = TRUE
  )

  invisible(TRUE)
}


#' generate screening config
#'
#' @export
generate_screening_config <- function(config_path,
                                      dbname = "literatureJuJu",
                                      host = "localhost",
                                      port = 5432,
                                      user = "postgres",
                                      batch_size = 20){

  config_ls <- list(dbname=dbname,
                    host=host,
                    port=port,
                    user=user,
                    batch_size=batch_size)
  jsonlite::write_json(config_ls,
                       path=config_path,
                       pretty=TRUE,
                       auto_unbox=TRUE)

}

#' get screening config
#'
#' @export
get_screening_config <- function(config_path){

  cfg <- jsonlite::read_json(config_path,
                             simplifyVector = TRUE)

  validate_database_params(cfg)

  return(cfg)

}

#' get screening tasks
#'
#' @export
get_screening_tasks <- function(config_path,
                                task_id=NULL){

  cfg <- jsonlite::read_json(config_path,
                             simplifyVector = TRUE)

  validate_task_list(cfg)

  if (is.null(task_id)) {

    return(cfg)

  }else{

    return(cfg[[task_id]])

  }

}

#' init screening tasks
#'
#' @export
init_screening_tasks <- function(config_path){

  # tk_ls <- list(
  #   "task_1" = list(
  #   "table_information" = list(
  #     "table_name" = "",
  #     "topic" = list(
  #       "1" = "",
  #       "2" = ""
  #     )
  #   ),
  #   "screen_criteria" = list(
  #     "inclusion" = list(
  #       "1" = "",
  #       "2" = ""
  #     ),
  #     "exclusion" = list(
  #       "1" = "",
  #       "2" = ""
  #     )
  #   )
  # ))

  validate_config_path(config_path)

  tk_ls <- list()

  jsonlite::write_json(jsonlite::unbox(list()),
                       path=config_path,
                       pretty=TRUE,
                       auto_unbox=TRUE)

  invisible(config_path)

}

#' add screening tasks
#'
#' @export
add_screening_tasks <- function(config_path,
                                table_name,
                                topic,
                                inclusion,
                                exclusion = list()){

  if (!file.exists(config_path)) {
    init_screening_tasks()
  }

  tk_ls <- jsonlite::read_json(
    config_path,
    simplifyVector = TRUE
  )

  # Generate task ID
  task_num <- if (length(tk_ls) == 0L) {
    1L
  } else {
    task_ids <- as.integer(
      sub("^task_", "", names(tk_ls))
    )

    if (anyNA(task_ids)) {
      stop("Invalid task identifiers in the configuration file.")
    }

    max(task_ids) + 1L
  }

  task_id <- paste0("task_", task_num)

  # Construct new task
  tk_ls[[task_id]] <- list(
    "table_information" = list(
      table_name = table_name,
      topic = topic
      ),
    "screen_criteria" = list(
      inclusion = inclusion,
      exclusion = exclusion
    ))

  validate_task_list(tk_ls)

  # Save configuration
  jsonlite::write_json(
    tk_ls,
    path = config_path,
    pretty = TRUE,
    auto_unbox = TRUE
  )

  invisible(config_path)

}

#' Validate literature screening task list
#'
validate_task_list <- function(tk_ls) {

  # 1. Validate top-level structure
  if (!is.list(tk_ls) || length(tk_ls) == 0) {
    stop("tk_ls must be a non-empty list.", call. = FALSE)
  }

  task_names <- names(tk_ls)

  if (is.null(task_names) ||
      anyNA(task_names) ||
      any(!nzchar(task_names)) ||
      anyDuplicated(task_names)) {
    stop("tk_ls must have unique, non-empty task names.",
         call. = FALSE)
  }

  if (any(!grepl("^task_[1-9][0-9]*$", task_names))) {
    stop("Task names must follow the format 'task_n', e.g. 'task_1'.",
         call. = FALSE)
  }

  # 2. Internal validation helper
  validate_text_list <- function(x, field, allow_empty = FALSE) {

    if (!is.list(x)) {
      stop(sprintf("'%s' must be a list.", field), call. = FALSE)
    }

    if (!allow_empty && length(x) == 0) {
      stop(sprintf("'%s' must not be empty.", field),
           call. = FALSE)
    }

    if (length(x) == 0) {
      return(invisible(TRUE))
    }

    item_names <- names(x)

    if (is.null(item_names) ||
        anyNA(item_names) ||
        any(!nzchar(item_names)) ||
        anyDuplicated(item_names) ||
        any(!grepl("^[1-9][0-9]*$", item_names))) {
      stop(
        sprintf("'%s' must have unique numeric names.", field),
        call. = FALSE
      )
    }

    if (!all(vapply(x, is.character, logical(1))) ||
        any(vapply(x, length, integer(1)) != 1L) ||
        any(!nzchar(trimws(unlist(x))))) {
      stop(
        sprintf("All elements in '%s' must be non-empty character strings.",
                field),
        call. = FALSE
      )
    }

    invisible(TRUE)
  }

  # 3. Validate each task
  for (task_name in task_names) {

    task <- tk_ls[[task_name]]

    if (!is.list(task)) {
      stop(sprintf("'%s' must be a list.", task_name),
           call. = FALSE)
    }

    required_fields <- c(
      "table_information",
      "screen_criteria"
    )

    if (!setequal(names(task), required_fields)) {
      stop(
        sprintf(
          "'%s' must contain exactly: %s.",
          task_name,
          paste(required_fields, collapse = ", ")
        ),
        call. = FALSE
      )
    }

    # 3.1 Table information
    table_info <- task$table_information

    if (!is.list(table_info) ||
        !setequal(names(table_info), c("table_name", "topic"))) {
      stop(
        sprintf(
          "'%s$table_information' must contain table_names and topic.",
          task_name
        ),
        call. = FALSE
      )
    }

    table_names <- table_info$table_name

    if (!is.character(table_names) ||
        length(table_names) == 0 ||
        anyNA(table_names) ||
        any(!nzchar(trimws(table_names)))) {
      stop(
        sprintf(
          "'%s$table_information$table_names' must be a non-empty character vector.",
          task_name
        ),
        call. = FALSE
      )
    }

    validate_text_list(
      table_info$topic,
      paste0(task_name, "$table_information$topic")
    )

    # 3.2 Screening criteria
    criteria <- task$screen_criteria

    if (!is.list(criteria) ||
        !setequal(names(criteria), c("inclusion", "exclusion"))) {
      stop(
        sprintf(
          "'%s$screen_criteria' must contain inclusion and exclusion.",
          task_name
        ),
        call. = FALSE
      )
    }

    validate_text_list(
      criteria$inclusion,
      paste0(task_name, "$screen_criteria$inclusion")
    )

    validate_text_list(
      criteria$exclusion,
      paste0(task_name, "$screen_criteria$exclusion"),
      allow_empty = TRUE
    )
  }

  invisible(TRUE)

}


#' Validate database connection parameters
#'
validate_database_params <- function(db_params) {

  # 1. Validate list
  if (!is.list(db_params) || length(db_params) == 0) {
    stop("db_params must be a non-empty list.", call. = FALSE)
  }

  # 2. Validate required fields
  required_fields <- c(
    "dbname",
    "host",
    "port",
    "user",
    "batch_size"
  )

  if (!setequal(names(db_params), required_fields) ||
      anyDuplicated(names(db_params))) {
    stop(
      paste(
        "db_params must contain exactly:",
        paste(required_fields, collapse = ", ")
      ),
      call. = FALSE
    )
  }

  # 3. Validate character parameters
  character_fields <- c(
    "dbname",
    "host",
    "user"
  )

  for (field in character_fields) {

    value <- db_params[[field]]

    if (!is.character(value) ||
        length(value) != 1L ||
        is.na(value) ||
        !nzchar(trimws(value))) {
      stop(
        sprintf("'%s' must be a non-empty character string.", field),
        call. = FALSE
      )
    }
  }

  # 4. Validate port
  port <- db_params$port

  if (!is.numeric(port) ||
      length(port) != 1L ||
      is.na(port) ||
      !is.finite(port) ||
      port != as.integer(port) ||
      port < 1 ||
      port > 65535) {
    stop(
      "'port' must be an integer between 1 and 65535.",
      call. = FALSE
    )
  }

  # 5. Validate batch size
  batch_size <- db_params$batch_size

  if (!is.numeric(batch_size) ||
      length(batch_size) != 1L ||
      is.na(batch_size) ||
      !is.finite(batch_size) ||
      batch_size != as.integer(batch_size) ||
      batch_size < 1) {
    stop(
      "'batch_size' must be a positive integer.",
      call. = FALSE
    )
  }

  invisible(TRUE)
}

#' Validate JSON configuration file path
#'
validate_config_path <- function(config_path) {

  # 1. Validate input type
  if (!is.character(config_path) ||
      length(config_path) != 1L ||
      is.na(config_path) ||
      !nzchar(trimws(config_path))) {
    stop(
      "'config_path' must be a non-empty character string.",
      call. = FALSE
    )
  }

  # 2. Validate file extension
  if (!grepl("\\.json$", config_path, ignore.case = TRUE)) {
    stop(
      "'config_path' must point to a JSON file (.json).",
      call. = FALSE
    )
  }

  # 3. Validate file existence
  if (!file.exists(config_path)) {
    stop(
      sprintf("Configuration file does not exist: %s", config_path),
      call. = FALSE
    )
  }

  # 4. Validate that it is a file
  if (dir.exists(config_path)) {
    stop(
      "'config_path' must point to a file, not a directory.",
      call. = FALSE
    )
  }

  # 5. Validate readability
  if (file.access(config_path, mode = 4) != 0) {
    stop(
      "'config_path' is not readable.",
      call. = FALSE
    )
  }

  invisible(TRUE)
}

#' get_command_startup_arg
#' @export
get_command_startup_arg <- function(name,
                                    args = commandArgs(trailingOnly = TRUE)) {

  idx <- match(name, args)

  if (is.na(idx) || idx == length(args)) {
    stop("Missing argument: ", name)
  }

  args[[idx + 1]]

}

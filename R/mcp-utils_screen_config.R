#' generate screening config
#'
#' @export
generate_screening_config <- function(dbname = "literatureJuJu",
                                      host = "localhost",
                                      port = 5432,
                                      user = "postgres",
                                      batch_size = 20){

  config_path <- system.file("MCP",
                             "screening_config.json",
                             package = "JuJu")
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
get_screening_config <- function(){

  config_path <- system.file("MCP",
                             "screening_config.json",
                             package = "JuJu")

  cfg <- jsonlite::read_json(config_path,
                             simplifyVector = TRUE)

  return(cfg)

}

#' init screening tasks
#'
#' @export
init_screening_tasks <- function(){

  config_path <- system.file("MCP",
                             "task_list.json",
                             package = "JuJu")
  # tk_ls <- list(
  #   "task_1"=list(
  #     "table_name" = "HBOC_art_(scopus)",
  #     "disease" = "Hereditary Breast and Ovarian Cancer Syndrome",
  #     "topic" = "Assisted Reproductive Technology",
  #     "inclusion" = list(
  #       "1" = "The research disease is limited to Hereditary Breast and Ovarian Cancer Syndrome(HBOC)",
  #       "2" = "The research results is about Assisted Reproductive Technology",
  #       "3" = "The type of reseach is clinical research, RCT primarily, cohort secondarily, and others excluded"
  #     ),
  #     "exclusion" = list()
  #   )
  # )

  tk_ls <- list()

  jsonlite::write_json(tk_ls,
                       path=config_path,
                       pretty=TRUE,
                       auto_unbox=TRUE)

}

#' add screening tasks
#'
#' @export
add_screening_tasks <- function(table_name,
                                disease,
                                topic,
                                inclusion,
                                exclusion = list()){

  config_path <- system.file(
    "MCP",
    "task_list.json",
    package = "JuJu"
  )

  if (!nzchar(config_path) ||
      !file.exists(config_path)) {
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
    table_name = table_name,
    disease = disease,
    topic = topic,
    inclusion = inclusion,
    exclusion = exclusion
  )

  # Save configuration
  jsonlite::write_json(
    tk_ls,
    path = config_path,
    pretty = TRUE,
    auto_unbox = TRUE
  )

  invisible(tk_ls)

}

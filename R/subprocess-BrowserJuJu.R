#' screen subprocess
screen_process <- function(browser,
                           database,
                           screen_data,
                           screen_label,
                           shiny_port,
                           save_path,
                           table_na){

  subprocess <- callr::r_bg(
    func = function(screen_data,
                    screen_label,
                    shiny_port,
                    save_path) {

      options(
        shiny.launch.browser = FALSE,
        shiny.port = as.integer(shiny_port)
      )

      setwd(save_path)

      screen_data <- screen_data |>
        as.data.frame()

      screen_data$label <- paste0(
        "ref_",
        seq_len(nrow(screen_data))
      )

      if (screen_label == "title") {

        revtools::screen_titles(screen_data)

      }else if (screen_label == "abstract") {

        revtools::screen_abstracts((screen_data))

      }

    },
    args = list(screen_data = screen_data,
                screen_label = screen_label,
                shiny_port = shiny_port,
                save_path=save_path),
    supervise = TRUE
  )

  assign(x = paste0("screen_shiny_",
                    screen_label,
                    "_",subprocess$get_pid(),
                    "_",as.integer(shiny_port)),
         value = subprocess,
         envir = browser@process_env)

  wait_for_shiny(process = subprocess,
                 port = as.integer(shiny_port))

  go_to_JuJu(browser = browser,
             url = glue::glue("http://127.0.0.1:{as.integer(shiny_port)}"))

  save_monitor_pid <- reticulate::py$start_save_monitor(script= system.file("Python",
                                                                            "monitor_save_data.py",
                                                                            package = "JuJu"),
                                                        port=as.integer(browser@port),
                                                        shiny_url=glue::glue("http://127.0.0.1:{as.integer(shiny_port)}"),
                                                        filename=table_na)

  assign(x = paste0("save_data_",
                    screen_label,
                    "_",subprocess$get_pid(),
                    "_",as.integer(shiny_port)),
         value = ps::ps_handle(save_monitor_pid),
         envir = browser@process_env)

  listening_shiny_process(browser = browser,
                          shiny_process = subprocess,
                          save_path = save_path,
                          table_na = table_na,
                          screen_label = screen_label,
                          database = database,
                          shiny_port = shiny_port)

  return(browser)

}

#' wait_for_shiny
wait_for_shiny <- function(process,
                           port,
                           timeout = 120) {

  start_time <- Sys.time()

  repeat {

    if (!process$is_alive()) {
      stop("Shiny process exited unexpectedly.")
    }

    result <- tryCatch({

      suppressWarnings(
        con <- socketConnection(
          host = "127.0.0.1",
          port = port,
          open = "r+",
          blocking = TRUE,
          timeout = 1
        )
      )

      close(con)
      TRUE

    }, error = function(e) {
      FALSE
    })

    if (result) {
      return(invisible(TRUE))
    }

    elapsed <- as.numeric(
      difftime(Sys.time(), start_time, units = "secs")
    )

    if (elapsed >= timeout) {
      stop("Timeout: Shiny server failed to start.")
    }

    Sys.sleep(0.2)
  }
}

#' listening_shiny_process
listening_shiny_process <- function(browser,
                                    shiny_process,
                                    save_path,
                                    table_na,
                                    screen_label,
                                    database,
                                    shiny_port){

  subprocess <- callr::r_bg(
    func = function(shiny_pid,
                    save_path,
                    table_na,
                    screen_label,
                    dbname,
                    host,
                    port,
                    user) {

      if (screen_label == "title") {

        res_col <- "screened_titles"
        first_num <- 1

      } else if (screen_label == "abstract"){

        res_col <- "screened_abstract"
        first_num <- 2

      }

      shiny_prc <- ps::ps_handle(shiny_pid)

      while(TRUE){
        if (ps::ps_is_running(shiny_prc)) {

          Sys.sleep(1)

        }else{

          tryCatch(
            expr = {
              database <- JuJu::DataBaseJuJu(dbname = dbname,
                                             host = host,
                                             port = port,
                                             user = user)
            },
            error = function(e) {

              log_file <- paste0(getwd(),"/listening_shiny.log")

              log_message <- sprintf(
                "[%s] ERROR: %s\nCALL: %s\n\n",
                format(Sys.time(), "%Y-%m-%d %H:%M:%S"),
                conditionMessage(e),
                paste(deparse(conditionCall(e)), collapse = " ")
              )

              cat(
                log_message,
                file = log_file,
                append = TRUE
              )

              NULL
            })

          saved_files <- list.files(
            path = save_path,
            pattern = paste0("^", stringr::str_escape(table_na), "_"),
            recursive = TRUE,
            full.names = TRUE,
            ignore.case = TRUE
          )

          if (length(saved_files)>0) {

            ids <- saved_files |>
              basename() |>
              stringr::str_match("_(\\d+)\\.") |>
              (\(x) as.integer(x[, 2]))()

            max_file <- saved_files[which.max(ids)] |>
              readRDS() |>
              dplyr::mutate(
                "{res_col}" := dplyr::case_when(
                  is.na(.data[[res_col]]) ~ as.integer(glue::glue("{first_num}0")),
                  .data[[res_col]] == "selected" ~ as.integer(glue::glue("{first_num}1")),
                  .data[[res_col]] == "excluded" ~ as.integer(glue::glue("{first_num}2")),
                  .data[[res_col]] == "unknown" ~ as.integer(glue::glue("{first_num}3"))
                )
              ) |>
              dplyr::filter(.data[[res_col]] != screen_flag)

            tryCatch(
              expr = {

                lapply(seq(nrow(max_file)),FUN = function(r,
                                                          df,
                                                          res_col){

                  doi <- df[r,"doi"]
                  screen_flag <- df[r,res_col]
                  JuJu::update_literature_table(database = database,
                                                doi = doi,
                                                aim_col = res_col,
                                                value = screen_flag)

                  invisible(NULL)

                },
                df = max_file,
                res_col = res_col)

              },
              error = function(e) {

                log_file <- r"(C:\Users\91085\Desktop\test_screen.log)"

                log_message <- sprintf(
                  "[%s] ERROR: %s\nCALL: %s\n\n",
                  format(Sys.time(), "%Y-%m-%d %H:%M:%S"),
                  conditionMessage(e),
                  paste(deparse(conditionCall(e)), collapse = " ")
                )

                cat(
                  log_message,
                  file = log_file,
                  append = TRUE
                )

                NULL
              })

            saveRDS(max_file,r"(C:\Users\91085\Desktop\test_screen.rds)")

          }

          break

        }
      }
    },
    args = list(shiny_pid = shiny_process$get_pid(),
                save_path = save_path,
                table_na = table_na,
                screen_label = screen_label,
                dbname=database@dbname,
                host=database@host,
                port=database@port,
                user=database@user),
    supervise = TRUE)

  assign(x = paste0("listening_shiny_",
                    screen_label,
                    "_",subprocess$get_pid(),
                    "_",as.integer(shiny_port)),
         value = subprocess,
         envir = browser@process_env)

  return(browser)

}

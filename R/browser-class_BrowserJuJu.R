#' @include browser-utils_BrowserJuJu.R
#' @include database-class_DataBaseJuJu.R
#' @include data_model-literature.R
#' @include subprocess-BrowserJuJu.R
NULL

#' the S4 Class BrowserJuJu
#'
#' @slot user_data_dir the user data directory of chrome
#' @slot port the portal to connect
#' @slot chrome_path the chrome application path
#' @export

setClass(Class="BrowserJuJu",
         slots = c(
           chrome_path="character",
           user_data_dir="character",
           port="numeric",
           process_env="environment"
         ))

#' create BrowserJuJu
#'
#' @export

BrowserJuJu <- function(user_data_dir,
                        chrome_path,
                        save_dir,
                        port=9222){

  browser <- new(Class = "BrowserJuJu",
                 user_data_dir = user_data_dir,
                 chrome_path = chrome_path,
                 port = as.integer(port),
                 process_env = new.env()) |>
    start_chrome(user_data_dir=user_data_dir,
                 chrome_path=chrome_path,
                 port=port)

  return(browser)

}

#' restart_BrowserJuJu
#'
#' @export
setMethod(f = "restart_BrowserJuJu",
          signature = signature(browser = "BrowserJuJu"),
          definition = function(browser,
                                ...){

            chrome_ps <- ls(envir = browser@process_env,
                            pattern = "^chrome")

            for (ps in chrome_ps) {
              handle <- get(chrome_ps,
                            envir = browser@process_env)
              ps::ps_kill(handle)

            }

            rm(list = chrome_ps,
               envir = browser@process_env)

            reticulate::py$start_chrome(chrome_path=browser@chrome_path,
                                        user_data_dir=browser@user_data_dir,
                                        port=as.integer(browser@port))

            chrome_process <- Sys.getpid() |>
              ps::ps_handle() |>
              ps::ps_children() |>
              Filter(
                f = function(x) ps::ps_name(x) == "chrome.exe",
                x = _
              )

            if (length(chrome_process)>0) {

              lapply(chrome_process,
                     function(prc){

                       prc_na <- paste0("chrome_",ps::ps_pid(prc))

                       assign(x = prc_na,
                              value = prc,
                              envir = browser@process_env)

                     })
            }

            invisible(NULL)

          })

#' go_to_JuJu
#'
#' @export
setMethod(f = "go_to_JuJu",
          signature = signature(browser="BrowserJuJu"),
          definition = function(browser,
                                url,
                                ...){

            reticulate::py$open_page(url=url,
                                     port=as.integer(browser@port))

          })



#' searching
#'
#' @export
setMethod(f="queryJuJu",
          signature = signature(browser="BrowserJuJu"),
          definition = function(browser,
                                query,
                                repo,
                                new_page = TRUE,
                                from_year=NULL,
                                to_year=NULL,
                                language=NULL,
                                document_type=NULL,
                                ...){

            reticulate::py$searching(query=query,
                                     port=as.integer(browser@port),
                                     repo=repo,
                                     new_page = new_page)

            reticulate::py$searching_limitation(repo=repo,
                                                from_year=as.integer(from_year),
                                                to_year=as.integer(to_year),
                                                language=language,
                                                document_type=document_type,
                                                port=as.integer(browser@port))
          })

#' export
#'
#' @export
setMethod(f = "exportJuJu",
          signature = signature(browser="BrowserJuJu"),
          definition = function(browser,
                                repo,
                                save_dir,
                                file_na=character(),
                                ...){

            if (length(file_na) == 0) {

              file_na <- NULL

            }

            reticulate::py$export(port=as.integer(browser@port),
                                  save_dir=save_dir,
                                  repo=repo,
                                  file_na=file_na)

          })

#' screenJuJu
#'
#' @export
setMethod(f = "screenJuJu",
          signature = signature(browser="BrowserJuJu",
                                database="DataBaseJuJu"),
          definition = function(browser,
                                database,
                                screen_label,
                                table_na=NULL,
                                dataset=NULL,
                                save_path=getwd(),
                                ...){

            if (is.null(table_na) && is.null(dataset)) {
              stop(
                "Exactly one of `table_na` and `dataset` must be non-NULL.",
                call. = FALSE
              )
            }

            if (is.null(save_path)){

              save_path <- tempdir()
              dir.create(save_path)

            }

            tryCatch(
              expr = {

                table_names <- database@dbinformation$table$literatureJuJu
                if (is.null(table_names)) {

                  table_names <- character()

                }

              },
              error = function(e){

                database <- create_schema_JuJu(database = database,
                                               schema_name = "literatureJuJu")

                table_names <- character()

              }
            )

            if (is.null(dataset)) {

              missing_table <- setdiff(table_na, table_names)

              if (length(missing_table) > 0) {
                stop(
                  sprintf(
                    "missing required table: %s",
                    paste(missing_table, collapse = ", ")
                  ),
                  call. = FALSE
                )
              }

              data <- read_table_JuJu(database = database,
                                      table_name = table_na,
                                      schema = "literatureJuJu") |>
                as.data.frame()

            } else{

              if (is.data.frame(dataset)) {

                dataset <- list(dataset)

              }

              lapply(dataset, function(df){

                required_cols <- c("doi", "title", "abstract")

                missing_cols <- setdiff(required_cols, colnames(df))

                if (length(missing_cols) > 0) {
                  stop(
                    sprintf(
                      "dataset is missing required columns: %s",
                      paste(missing_cols, collapse = ", ")
                    ),
                    call. = FALSE
                  )
                }

              })


              if ((!is.null(table_na)) &&
                  (length(dataset) <= length(table_na[!table_na %in% table_names]))) {

                table_na_diff <- table_na[!table_na %in% table_names]
                names(dataset) <- table_na_diff[seq(length(dataset))]

              } else {

                if (is.null(table_na)) {

                  na_num <- length(dataset)

                } else{

                  na_num <- length(dataset) - length(table_na[!table_na %in% table_names])

                }

                screen_table_nums <- as.integer(
                  sub(
                    "^screen_table_",
                    "",
                    grep("^screen_table_[0-9]+$", table_names, value = TRUE)
                  )
                )

                start_num <- if (length(screen_table_nums) == 0) {
                  1L
                } else {
                  max(screen_table_nums) + 1L
                }

                table_na_new <- paste0(
                  "screen_table_",
                  seq.int(start_num, length.out = na_num)
                )

                if (is.null(table_na)) {

                  names(dataset) <- table_na_new

                } else{

                  names(dataset) <- c(table_na[!table_na %in% table_names],
                                      table_na_new)
                }

              }

              build_bibliography_DataBaseJuJu(database = database,
                                              dataset = dataset)

              table_na <- names(dataset)
              data <- read_table_JuJu(database = database,
                                      table_name = table_na[1],
                                      schema = "literatureJuJu") |>
                as.data.frame()

            }

            port_num <- sum(
              startsWith(
                ls(envir = browser@process_env, all.names = TRUE),
                "screen"
              )
            )

            shiny_port <- 4231L+port_num

            browser <- browser |>
              screen_process(database=database,
                             screen_data=transfer_data_flag_for_screen(data),
                             screen_label=screen_label,
                             shiny_port=shiny_port,
                             save_path=save_path,
                             table_na=table_na)

            invisible(NULL)

          })

#' access_doi_JuJu
#'
#' @export
setMethod(f = "access_doi_JuJu",
          signature = signature(browser="BrowserJuJu"),
          definition = function(browser,
                                doi,
                                ...){

            reticulate::py$open_page(url=glue::glue("https://doi.org/{doi}"),
                                     port= as.integer(browser@port))

            invisible(NULL)

          })

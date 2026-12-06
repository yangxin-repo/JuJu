#' @include utils_BrowserJuJu.R
#' @include class_DataBaseJuJu.R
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

  reticulate::py$start_chrome(chrome_path=chrome_path,
                              user_data_dir=user_data_dir,
                              port=as.integer(port))

  browser <- new(Class = "BrowserJuJu",
                 user_data_dir = user_data_dir,
                 chrome_path = chrome_path,
                 port = as.integer(port),
                 process_env = new.env())

  chrome_process <- Sys.getpid() |>
    ps::ps_handle() |>
    ps::ps_children() |>
    Filter(
      f = function(x) ps::ps_name(x) == "chrome.exe",
      x = _
    )

  if (length(chrome_process)>0) {

    lapply(chrome_process, function(prc){

      prc_na <- paste0("chrome_",ps::ps_pid(prc))

      assign(x = prc_na,
             value = prc,
             envir = browser@process_env)

    })

  }

  return(browser)

}

#' verification
#'
#' @export
setMethod(f = "verificationJuJu",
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
setGeneric(name = "queryJuJu",
           def = function(browser,
                          query,
                          repo,
                          new_page = TRUE,
                          from_year=NULL,
                          to_year=NULL,
                          language=NULL,
                          document_type=NULL,
                          ...){

             standardGeneric("queryJuJu")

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
setGeneric(name = "exportJuJu",
           def = function(browser,
                          query,
                          save_dir,
                          file_na=character(),
                          ...){

             standardGeneric("exportJuJu")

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
                                table_na,
                                screen,
                                save_path=getwd(),
                                ...){

            data <- read_table_JuJu(database = database,
                                   table_name = table_na,
                                   schema = "literatureJuJu") |>
              as.data.frame()

            port_num <- sum(
              startsWith(
                ls(envir = browser@process_env, all.names = TRUE),
                "screen"
              )
            )

            screen_process <- callr::r_bg(
              func = function(x,
                              screen,
                              port_num,
                              save_path) {

                options(
                  shiny.launch.browser = FALSE,
                  shiny.port = as.integer(4231L+port_num)
                )

                setwd(save_path)

                if (screen == "title") {

                  revtools::screen_titles(x)

                }else if (screen == "abstract") {

                  revtools::screen_abstracts(x)

                }

              },
              args = list(x = data,
                          screen = screen,
                          port_num = port_num,
                          save_path=save_path),
              supervise = TRUE
            )

            assign(x = paste0("screen_shiny_",screen,
                              "_",screen_process$get_pid(),
                              "_",as.integer(4231L+port_num)),
                   value = screen_process,
                   envir = browser@process_env)

            wait_for_shiny(process = screen_process,
                           port = as.integer(4231L+port_num))

            reticulate::py$open_page(url=glue::glue("http://127.0.0.1:{as.integer(4231L+port_num)}"),
                                     port= as.integer(browser@port))

            save_monitor_pid <- reticulate::py$start_save_monitor(script= system.file("Python",
                                                                  "monitor_save_data.py",
                                                                  package = "JuJu"),
                                                                  port=as.integer(browser@port),
                                                                  shiny_url=glue::glue("http://127.0.0.1:{as.integer(4231L+port_num)}"),
                                                                  filename=table_na)

            assign(x = paste0("save_data_",screen,
                              "_",screen_process$get_pid(),
                              "_",as.integer(4231L+port_num)),
                   value = ps::ps_handle(save_monitor_pid),
                   envir = browser@process_env)

            listening_shiny_process <- callr::r_bg(
              func = function(browser,
                              shiny_pid) {
                shiny_prc <- ps::ps_handle(shiny_pid)

                while(TRUE){
                  if (ps::ps_is_running(shiny_prc)) {

                    Sys.sleep(1)

                  }else{

                    cat("shiny is shutdown")

                    break

                  }
                }
              },
              args = list(browser = browser,
                          shiny_pid = screen_process$get_pid()),
              supervise = TRUE)

            assign(x = paste0("listening_shiny_",screen,
                              "_",listening_shiny_process$get_pid(),
                              "_",as.integer(4231L+port_num)),
                   value = listening_shiny_process,
                   envir = browser@process_env)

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

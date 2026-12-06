#' access_doi_JuJu
#'
#' @export
setGeneric(name = "access_doi_JuJu",
           def = function(browser,
                          doi,
                          ...){

             standardGeneric("access_doi_JuJu")

           })

#' verification
#'
#' @export
setGeneric(name = "verificationJuJu",
           def = function(browser,
                          url,
                          ...){

             standardGeneric("verificationJuJu")

           })

#' is_alive_BrowserJuJu
#'
#' @export
setGeneric(name = "is_alive_BrowserJuJu",
           def = function(browser,
                          ...){

             standardGeneric("is_alive_BrowserJuJu")

           })

#' screenJuJu
#'
#' @export
setGeneric(name = "screenJuJu",
           def = function(browser,
                          database,
                          table_na,
                          screen,
                          save_path=getwd(),
                          ...){
             standardGeneric("screenJuJu")
           })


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

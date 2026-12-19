#' access_doi_JuJu
#'
#' @export
setGeneric(name = "access_doi_JuJu",
           def = function(browser,
                          doi,
                          ...){

             standardGeneric("access_doi_JuJu")

           })

#' go_to_JuJu
#'
#' @export
setGeneric(name = "go_to_JuJu",
           def = function(browser,
                          url,
                          ...){

             standardGeneric("go_to_JuJu")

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
                          screen_label,
                          table_na=NULL,
                          dataset=NULL,
                          save_path=getwd(),
                          ...){
             standardGeneric("screenJuJu")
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

#' restart_BrowserJuJu
#'
#' @export
setGeneric(name = "restart_BrowserJuJu",
           def = function(browser,
                          ...){

             standardGeneric("restart_BrowserJuJu")

           })

#' start chrome
start_chrome <- function(browser,
                         chrome_path,
                         user_data_dir,
                         port){

  reticulate::py$start_chrome(chrome_path=chrome_path,
                              user_data_dir=user_data_dir,
                              port=as.integer(port))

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

  return(browser)

}

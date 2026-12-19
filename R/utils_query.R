#'
#' #' the query pipeline
#' #'
#' #' @export
#' query_pipeline_JuJu <- function(browser,
#'                                 query_list,
#'                                 repo,
#'                                 save_dir,
#'                                 from_year=NULL,
#'                                 to_year=NULL,
#'                                 language=NULL,
#'                                 document_type=NULL,
#'                                 export=TRUE){
#'
#'   lapply(names(query_list),function(query_na,
#'                                     browser,
#'                                     query_list,
#'                                     repo,
#'                                     save_dir,
#'                                     from_year,
#'                                     to_year,
#'                                     language,
#'                                     document_type){
#'
#'     query <- query_list[[query_na]]
#'     queryJuJu(browser = browser,
#'               query = query,
#'               repo = repo,
#'               new_page = FALSE,
#'               from_year = from_year,
#'               to_year = to_year,
#'               language = language,
#'               document_type = document_type)
#'
#'     Sys.sleep(3)
#'
#'     if (export) {
#'
#'       exportJuJu(browser = browser,
#'                  repo = repo,
#'                  save_dir = save_dir,
#'                  file_na = gsub("\\s+", "_", trimws(query_na)))
#'
#'     }
#'
#'   },
#'   browser=browser,
#'   query_list=query_list,
#'   repo=repo,
#'   save_dir=save_dir,
#'   from_year=from_year,
#'   to_year=to_year,
#'   language=language,
#'   document_type=document_type)
#'
#'   invisible(NULL)
#'
#' }

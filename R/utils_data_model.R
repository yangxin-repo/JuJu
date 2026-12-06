#' update_screen_flag
#'
#' @export
setGeneric(name = "update_screen_flag",
           def = function(database,
                          screen_flag,
                          ...){
             standardGeneric("update_screen_flag")
           })

#' insert_literature_doi_JuJu
#'
#' @export
setGeneric(name="insert_literature_doi_JuJu",
           def = function(database,
                          doi,
                          ...){
             standardGeneric("insert_literature_doi_JuJu")
           })

#' insert_literature_screen_JuJu
#'
#' @export
setGeneric(name="insert_literature_screen_JuJu",
           def = function(database,
                          literature_df,
                          table_name,
                          ...){
             standardGeneric("insert_literature_screen_JuJu")
           })

#' build_bibliography_DataBaseJuJu
#'
#' @export
setGeneric(name = "build_bibliography_DataBaseJuJu",
           def = function(database,
                          bibliography_files,
                          ...){
             standardGeneric("build_bibliography_DataBaseJuJu")
           })

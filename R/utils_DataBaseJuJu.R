
#' create_screen_table_JuJu
#'
#' @export
setGeneric(name = "create_screen_table_JuJu",
           def = function(database,
                          table_name,
                          replace = FALSE,
                          ...){
             standardGeneric("create_screen_table_JuJu")
           })

#' sync_trigger_JuJu
#'
setGeneric(name = "sync_trigger_JuJu",
           def = function(database,
                          from_table,
                          to_table,
                          schema_name,
                          sync_col,
                          foreign_col,
                          init=FALSE,
                          ...){
             standardGeneric("sync_trigger_JuJu")
           })

#### utils function
database_exists <- function(con,
                            database_name) {

  result <- DBI::dbGetQuery(
    con,
    "SELECT EXISTS (
       SELECT 1
       FROM pg_database
       WHERE datname = $1
     ) AS db_exists",
    params = list(database_name)
  )

  return(result$db_exists[[1]])

}

verify_connection_JuJu <- function(database){

  if (!DBI::dbIsValid(database@dbconnection)) {

    database@dbconnection <- DBI::dbConnect(RPostgres::Postgres(),
                                            dbname=database@dbname,
                                            host = database@host,
                                            user = database@user,
                                            port = as.integer(database@port),
                                            password=database@password)

  }

  return(database)

}

#' get_bibliography_from_directory
#'
#' @export
get_bibliography_from_directory <- function(directory,
                                            repo){

  list.files(
    path = directory,
    pattern = glue::glue("\\({repo}\\)\\.[^.]+$"),
    recursive = TRUE,
    full.names = TRUE,
    ignore.case = TRUE
  )

}

#' create_literature_table_JuJu
#'
#' @export
setGeneric(name = "create_literature_table_JuJu",
           def = function(database,
                          force_replace = FALSE,
                          ...){
             standardGeneric("create_literature_table_JuJu")
           })

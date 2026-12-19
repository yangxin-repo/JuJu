#' create_table_JuJu
#'
#' @export
setGeneric(name = "create_table_JuJu",
           def = function(database,
                          schema_name,
                          table_name,
                          cols_def="()",
                          force=FALSE,
                          force_verification=TRUE,
                          ...){
             standardGeneric("create_table_JuJu")
           })

#' delete_table_JuJu
#'
#' @export
setGeneric(name = "delete_table_JuJu",
           def = function(database,
                          schema_name,
                          table_name,
                          delete_verification=TRUE,
                          ...){
             standardGeneric("delete_table_JuJu")
           })

#' create_schema_JuJu
#'
#' @export
setGeneric(name = "create_schema_JuJu",
           def = function(database,
                          schema_name,
                          force=FALSE,
                          force_verification=TRUE,
                          ...){
             standardGeneric("create_schema_JuJu")
           })

#' delete_schema_JuJu
#'
#' @export
setGeneric(name = "delete_schema_JuJu",
           def = function(database,
                          schema_name,
                          delete_verification=TRUE,
                          ...){
             standardGeneric("delete_schema_JuJu")
           })

#' read_table_JuJu
#'
#' @export
setGeneric(name = "read_table_JuJu",
           def = function(database,
                          table_name,
                          schema="public",
                          ...){
             standardGeneric("read_table_JuJu")
           })

#' get_database_info
get_database_info <- function(con){

  database_na <- DBI::dbGetQuery(con,
                                 "
                                SELECT datname
                                FROM pg_database
                                WHERE datistemplate = FALSE
                                ORDER BY datname
                                ") |>
    unlist()

  schema_na <- DBI::dbGetQuery(con,
                               "
                              SELECT schema_name
                              FROM information_schema.schemata
                              ORDER BY schema_name
                            ") |>
    unlist()

  table_na <- lapply(schema_na,
                     function(schema,
                              con){
    DBI::dbGetQuery(con,
                    "
      SELECT table_name
      FROM information_schema.tables
      WHERE table_schema = $1
      ORDER BY table_name
      ",
                    params = list(schema))$table_name
  },
  con=con) |>
    setNames(schema_na)

  dbinfo <- list("database"=database_na,
                 "schema"=schema_na,
                 "table"=table_na)

  return(dbinfo)

}

#' build_database_connection
build_database_connection <- function(dbname,
                                      host,
                                      user,
                                      port,
                                      password=NULL){

  if (dbname == "postgres") {

    con <- DBI::dbConnect(RPostgres::Postgres(),
                          dbname=dbname,
                          host = host,
                          user = user,
                          port = as.integer(port),
                          password=password)

  } else {

    con <- DBI::dbConnect(RPostgres::Postgres(),
                          dbname="postgres",
                          host = host,
                          user = user,
                          port = as.integer(port),
                          password=password)

    if (database_exists(con,dbname)) {

      con <- DBI::dbConnect(RPostgres::Postgres(),
                            dbname=dbname,
                            host = host,
                            user = user,
                            port = as.integer(port),
                            password=password)

    } else {

      sql <- paste0("CREATE DATABASE ",
                    DBI::dbQuoteIdentifier(con, dbname))

      DBI::dbExecute(con, sql)

      con <- DBI::dbConnect(RPostgres::Postgres(),
                            dbname=dbname,
                            host = host,
                            user = user,
                            port = as.integer(port),
                            password=password)

    }
  }

  return(con)

}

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

#' verify the database connection
verify_database_connection <- function(database){

  if (!DBI::dbIsValid(database@dbconnection)) {

    database@dbconnection <- DBI::dbConnect(RPostgres::Postgres(),
                                            dbname=database@dbname,
                                            host = database@host,
                                            user = database@user,
                                            port = as.integer(database@port))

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

#' password enter window
password_enter_window <- function(){

  tt <- tcltk::tktoplevel()
  tcltk::tktitle(tt) <- "password enter"
  pass_var <- tcltk::tclVar("")

  tcltk::tkpack(tcltk::tklabel(tt, text = "please enter password："))
  entry <- tcltk::tkentry(tt, textvariable = pass_var, show = "*")
  tcltk::tkpack(entry)

  on_ok <- function() {
    tcltk::tkdestroy(tt)
  }
  tcltk::tkpack(tcltk::tkbutton(tt, text = "confirm", command = on_ok))

  tcltk::tkwait.window(tt)

  password <- tcltk::tclvalue(pass_var)

  return(password)
}

#' @include database-utils_DataBaseJuJu.R
NULL

#' the S4 Class DataBaseJuJu
#'
#' @slot dbname the database name
#' @slot host the host
#' @slot user the user
#' @slot port the port
#' @export

setClass(Class="DataBaseJuJu",
         slots = list(
           dbname="character",
           host="character",
           user="character",
           port="numeric",
           dbinformation="list",
           dbconnection="ANY"
         ))

#' create DataBaseJuJu
#'
#' @export

DataBaseJuJu <- function(dbname="postgres",
                         host="localhost",
                         user="postgres",
                         port=5432){

  tryCatch(
    expr = {
      con <- build_database_connection(dbname=dbname,
                                       host=host,
                                       user=user,
                                       port=port)
    },
    error = function(e){

      con <- build_database_connection(dbname=dbname,
                                       host=host,
                                       user=user,
                                       port=port,
                                       password = password_enter_window())

    })

  database <- new(Class = "DataBaseJuJu",
                  dbname = dbname,
                  host = host,
                  user = user,
                  port = as.integer(port),
                  dbconnection=con,
                  dbinformation=get_database_info(con))

  return(database)

}

#' read_table_JuJu
#'
#' @export
setMethod(f = "read_table_JuJu",
          signature = signature(database="DataBaseJuJu"),
          definition = function(database,
                                table_name,
                                schema="public",
                                ...){

            database <- verify_database_connection(database)
            df <- DBI::dbReadTable(database@dbconnection,
                                   DBI::Id(schema = schema,
                                           table = table_name)) |>
              dplyr::as_tibble()

            return(df)

          })

#' create_schema_JuJu
#'
#' @export
setMethod(f = "create_schema_JuJu",
          signature = signature(database="DataBaseJuJu"),
          definition = function(database,
                                schema_name,
                                force=FALSE,
                                force_verification=TRUE,
                                ...){

            DBI::dbExecute(
              database@dbconnection,
              "SET client_min_messages TO WARNING"
              )
            database <- verify_database_connection(database)

            schema_sql <- DBI::dbQuoteIdentifier(database@dbconnection, schema_name)

            if (force && force_verification) {
              force <- utils::askYesNo(
                paste0(
                  "Are you sure you want to drop table ", schema_name,
                  " and all dependent objects, then recreate it?\n",
                  "This operation cannot be undone."
                ),
                default = FALSE
              )
            }

            if (force) {

              DBI::dbExecute(
                database@dbconnection,
                paste0("DROP SCHEMA IF EXISTS ",
                       schema_sql,
                       " CASCADE")
              )

              DBI::dbExecute(
                database@dbconnection,
                paste0("CREATE SCHEMA ",
                       schema_sql)
              )

            }else{

              DBI::dbExecute(
                database@dbconnection,
                paste0("CREATE SCHEMA IF NOT EXISTS ",
                       schema_sql)
              )

            }

            database@dbinformation <- get_database_info(database@dbconnection)

            return(database)

          })

#' create_table_JuJu
#'
#' @export
setMethod(f = "create_table_JuJu",
          signature = signature(database="DataBaseJuJu",
                                cols_def="character"),
          definition = function(database,
                                schema_name,
                                table_name,
                                cols_def="()",
                                force=FALSE,
                                force_verification=TRUE,
                                ...){

            DBI::dbExecute(
              database@dbconnection,
              "SET client_min_messages TO WARNING"
            )

            database <- verify_database_connection(database)

            create_schema_JuJu(database = database,
                               schema_name = schema_name)

            schema_sql <- DBI::dbQuoteIdentifier(database@dbconnection, schema_name)
            table_sql <- DBI::dbQuoteIdentifier(database@dbconnection, table_name)

            create_sql <- paste0(
              "CREATE TABLE ",
              if (!force) "IF NOT EXISTS " else "",
              schema_sql, ".", table_sql
            )

            create_sql <- glue::glue("{create_sql}
                                      {cols_def}")

            if (force && force_verification) {
              force <- utils::askYesNo(
                paste0(
                  "Are you sure you want to drop table ", table_name,
                  " and all dependent objects, then recreate it?\n",
                  "This operation cannot be undone."
                ),
                default = FALSE
              )
            }

            if (force) {

              DBI::dbExecute(
                database@dbconnection,
                paste0("DROP TABLE IF EXISTS ",
                       schema_sql,".",table_sql,
                       " CASCADE")
              )
            }

            DBI::dbExecute(database@dbconnection, create_sql)

            database@dbinformation <- get_database_info(database@dbconnection)

            invisible(schema_name)

          })

#' delete_table_JuJu
#'
#' @export
setMethod(f = "delete_table_JuJu",
          signature = signature(database="DataBaseJuJu"),
          definition = function(database,
                                schema_name,
                                table_name,
                                delete_verification=TRUE,
                                ...){

            database <- verify_database_connection(database)

            database@dbinformation <- get_database_info(database@dbconnection)

            schema_sql <- DBI::dbQuoteIdentifier(database@dbconnection, schema_name)
            table_sql <- DBI::dbQuoteIdentifier(database@dbconnection, table_name)

            if (delete_verification) {
              user_verification <- utils::askYesNo(
                paste0(
                  "Are you sure you want to drop table ", table_name,
                  " and all dependent objects, then recreate it?\n",
                  "This operation cannot be undone."
                ),
                default = FALSE
              )
            } else{

              user_verification <- TRUE

            }

            if (user_verification) {

              drop_sql <- paste("DROP TABLE IF EXISTS",
                                schema_sql, ".", table_sql)
              DBI::dbExecute(database@dbconnection, drop_sql)

            }

            invisible(table_name)

          })

#' sync_trigger_JuJu
#'
setMethod(f = "sync_trigger_JuJu",
          signature = signature(database="DataBaseJuJu"),
          definition = function(database,
                                from_table,
                                to_table,
                                schema_name,
                                sync_col,
                                foreign_col,
                                init=FALSE,
                                ...){

            qsync_col <- DBI::dbQuoteIdentifier(database@dbconnection,
                                                sync_col)

            qforeign_col <- DBI::dbQuoteIdentifier(database@dbconnection,
                                                   foreign_col)

            qschema <- DBI::dbQuoteIdentifier(database@dbconnection,
                                              schema_name)

            qto_table <- paste0(
              qschema, ".",
              DBI::dbQuoteIdentifier(database@dbconnection,
                                     to_table)
            )

            qfrom_table <- paste0(
              qschema, ".",
              DBI::dbQuoteIdentifier(database@dbconnection,
                                     from_table)
            )

            qinit_function <- paste0(
              qschema, ".",
              DBI::dbQuoteIdentifier(
                database@dbconnection, paste0(to_table,
                                              glue::glue("_init_{sync_col}"))
              )
            )

            qsync_function <- paste0(
              qschema, ".",
              DBI::dbQuoteIdentifier(
                database@dbconnection, paste0(to_table,
                                              glue::glue("_sync_{sync_col}"))
              )
            )

            qinit_trigger <- DBI::dbQuoteIdentifier(
              database@dbconnection,
              glue::glue("init_{sync_col}")
            )

            qsync_trigger <- DBI::dbQuoteIdentifier(
              database@dbconnection,
              glue::glue("sync_{sync_col}")
            )

            DBI::dbWithTransaction(database@dbconnection, {

              DBI::dbExecute(
                database@dbconnection,
                "SET LOCAL client_min_messages TO WARNING"
              )

              if (init) {

                init_function_sql <- glue::glue("
                CREATE OR REPLACE FUNCTION {qinit_function}()
                RETURNS TRIGGER AS $$
                BEGIN

                SELECT l.{qsync_col}
                INTO NEW.{qsync_col}
                FROM {qfrom_table} AS l
                WHERE l.{foreign_col} = NEW.{foreign_col};

                IF NOT FOUND THEN
                  RAISE EXCEPTION
                    '{foreign_col} does not exist in {from_table}: %', NEW.{foreign_col};
                END IF;

                RETURN NEW;

                END;
                $$ LANGUAGE plpgsql")

                DBI::dbExecute(database@dbconnection, init_function_sql)

                DBI::dbExecute(
                  database@dbconnection,
                  glue::glue("
                  DROP TRIGGER IF EXISTS {qinit_trigger}
                  ON {qto_table}
                  ")
                )

                init_trigger_sql <- glue::glue("
                                    CREATE TRIGGER {qinit_trigger}
                                    BEFORE INSERT ON {qto_table}
                                    FOR EACH ROW
                                    EXECUTE FUNCTION {qinit_function}()
                                    ")

                DBI::dbExecute(database@dbconnection, init_trigger_sql)

              }



              sync_function_sql <- glue::glue("
                                   CREATE OR REPLACE FUNCTION {qsync_function}()
                                   RETURNS TRIGGER AS $$
                                   BEGIN

                                   UPDATE {qto_table} AS target
                                   SET {qsync_col} = NEW.{qsync_col}
                                   WHERE target.{qforeign_col} = NEW.{qforeign_col}
                                     AND target.{qsync_col} IS DISTINCT FROM NEW.{qsync_col};

                                   RETURN NEW;

                                  END;
                                  $$ LANGUAGE plpgsql
                                  ")

              DBI::dbExecute(database@dbconnection, sync_function_sql)

              DBI::dbExecute(
                database@dbconnection,
                glue::glue("
                DROP TRIGGER IF EXISTS {qsync_trigger}
                ON {qfrom_table}
                ")
              )

              sync_trigger_sql <- glue::glue("
                                  CREATE TRIGGER {qsync_trigger}
                                  AFTER UPDATE OF {qsync_col} ON {qfrom_table}
                                  FOR EACH ROW
                                  WHEN (
                                    OLD.{qsync_col} IS DISTINCT FROM NEW.{qsync_col}
                                  )
                                  EXECUTE FUNCTION {qsync_function}()
                                  ")

              DBI::dbExecute(database@dbconnection, sync_trigger_sql)

            })

          })


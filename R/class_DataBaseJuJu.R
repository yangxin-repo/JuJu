#' @include utils_DataBaseJuJu.R
NULL

#' the S4 Class DataBaseJuJu
#'
#' @slot dbname the database name
#' @slot host the host
#' @slot user the user
#' @slot port the port
#' @slot password the password
#' @export

setClass(Class="DataBaseJuJu",
         slots = list(
           dbname="character",
           host="character",
           user="character",
           port="numeric",
           password="character",
           dbinformation="list",
           dbconnection="ANY"
         ))

#' create DataBaseJuJu
#'
#' @export

DataBaseJuJu <- function(password,
                         dbname="postgres",
                         host="localhost",
                         user="postgres",
                         port=5432){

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

  table_na <- lapply(schema_na,function(schema,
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

  database <- new(Class = "DataBaseJuJu",
                  dbname = dbname,
                  host = host,
                  user = user,
                  port = as.integer(port),
                  password=password,
                  dbconnection=con,
                  dbinformation=list("database"=database_na,
                                     "schema"=schema_na,
                                     "table"=table_na))

  return(database)

}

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

#' read_table_JuJu
#'
#' @export
setMethod(f = "read_table_JuJu",
          signature = signature(database="DataBaseJuJu"),
          definition = function(database,
                                table_name,
                                schema="public",
                                ...){

            database <- verify_connection_JuJu(database)
            df <- DBI::dbReadTable(database@dbconnection,
                                   DBI::Id(schema = schema,
                                           table = table_name)) |>
              dplyr::as_tibble()

            return(df)

          })

#' create_schema_JuJu
#'
#' @export
setGeneric(name = "create_schema_JuJu",
           def = function(database,
                          schema_name,
                          ...){
             standardGeneric("create_schema_JuJu")
           })

#' create_schema_JuJu
#'
#' @export
setMethod(f = "create_schema_JuJu",
          signature = signature(database="DataBaseJuJu"),
          definition = function(database,
                                schema_name,
                                ...){

            sql <- paste0(
              "CREATE SCHEMA IF NOT EXISTS ",
              DBI::dbQuoteIdentifier(database@dbconnection, schema_name)
            )

            DBI::dbExecute(database@dbconnection,
                           sql)

            invisible(schema_name)

          })


#' create_literature_table_JuJu
#'
#' @export
setMethod(f = "create_literature_table_JuJu",
          signature = signature(database="DataBaseJuJu"),
          definition = function(database,
                                force_replace = FALSE,
                                ...){

            create_schema_JuJu(database=database,
                               schema_name="literatureJuJu")

            table_id <- paste0(
              DBI::dbQuoteIdentifier(database@dbconnection, "literatureJuJu"),
              ".",
              DBI::dbQuoteIdentifier(database@dbconnection, "literature")
            )

            if (force_replace) {
              confirm <- utils::askYesNo(
                paste0(
                  "Are you sure you want to drop table ", table_id,
                  " and all dependent objects, then recreate it?\n",
                  "This operation cannot be undone."
                ),
                default = FALSE
              )

              if (confirm) {
                DBI::dbExecute(
                  database@dbconnection,
                  glue::glue("DROP TABLE IF EXISTS {table_id} CASCADE")
                )
              }

            }

            DBI::dbExecute(database@dbconnection,
                           glue::glue("
                           CREATE TABLE IF NOT EXISTS {table_id} (
                           id BIGSERIAL PRIMARY KEY,
                           doi TEXT NOT NULL UNIQUE,

                           screen_flag SMALLINT NOT NULL DEFAULT 10,
                           CHECK (
                            screen_flag IN (
                                  10, 11, 12, 13,
                                  20, 21, 22, 23,
                                  30, 31, 32, 33
                              )
                           ),

                           created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
                           updated_at TIMESTAMPTZ NOT NULL DEFAULT now())
                                      "))

            invisible(NULL)

          })


#' create_screen_table_JuJu
#'
#' @export
setMethod(f = "create_screen_table_JuJu",
          signature = signature(database="DataBaseJuJu"),
          definition = function(database,
                                table_name,
                                replace = FALSE,
                                ...){

            schema_id <- DBI::dbQuoteIdentifier(database@dbconnection, "literatureJuJu")

            table_id <- paste0(
              schema_id,
              ".",
              DBI::dbQuoteIdentifier(database@dbconnection, table_name)
            )

            refer_id <- paste0(
              schema_id,
              ".",
              DBI::dbQuoteIdentifier(database@dbconnection, "literature")
              )

            if (replace) {

              DBI::dbExecute(
                database@dbconnection,
                glue::glue("DROP TABLE IF EXISTS {table_id} CASCADE")
              )

            }

            DBI::dbExecute(database@dbconnection,
                           glue::glue("
                           CREATE TABLE IF NOT EXISTS {table_id} (
                           id BIGSERIAL PRIMARY KEY,
                           doi TEXT NOT NULL UNIQUE,
                           title TEXT,
                           abstract TEXT,
                           screen_flag SMALLINT NOT NULL DEFAULT 10,
                           CHECK (
                            screen_flag IN (
                                  10, 11, 12, 13,
                                  20, 21, 22, 23,
                                  30, 31, 32, 33
                              )
                           ),

                           CONSTRAINT fk_literature_doi
                           FOREIGN KEY (doi)
                           REFERENCES {refer_id}(doi)
                           ON DELETE CASCADE
                           )"))

            sync_trigger_JuJu(database = database,
                              from_table = "literature",
                              to_table = table_name,
                              schema_name = "literatureJuJu",
                              sync_col = "screen_flag",
                              foreign_col = "doi",
                              init=TRUE)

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

                                   IF pg_trigger_depth() > 1 THEN
                                     RETURN NEW;
                                   END IF;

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


#' @include utils_data_model.R
NULL


#' initial_literature_model_JuJu
#'
#' @export
initial_literature_model_JuJu <- function(database){

  create_schema_JuJu(database=database,
                     schema_name = "literatureJuJu")

  DBI::dbExecute(database@dbconnection,
                 glue::glue("
                           CREATE TABLE literature (
                           id BIGSERIAL PRIMARY KEY,
                           doi TEXT NOT NULL UNIQUE,
                           screen_flag SMALLINT NOT NULL DEFAULT 0,
                           created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
                           updated_at TIMESTAMPTZ NOT NULL DEFAULT now())
                                      "))
}

#' insert_literature_doi_JuJu
#'
#' @export
setMethod(f="insert_literature_doi_JuJu",
          signature=signature(database="DataBaseJuJu"),
          definition = function(database,
                                doi,
                                ...){

            doi <- unlist(doi) |>
              as.character()

            liter_tbl <-  read_table_JuJu(database = database,
                                          table_name = "literature",
                                          schema = "literatureJuJu")

            if (nrow(liter_tbl) > 0) {
              diff_doi <- liter_tbl |>
                dplyr::select(doi) |>
                unlist() |>
                as.character() |>
                setdiff(doi)

            }else{

              diff_doi <- doi

            }

            literature_id <- paste0(
              DBI::dbQuoteIdentifier(database@dbconnection, "literatureJuJu"),
              ".",
              DBI::dbQuoteIdentifier(database@dbconnection, "literature"))

            if (length(diff_doi) > 0) {
              for (x in doi) {

                DBI::dbExecute(
                  database@dbconnection,
                  glue::glue(
                    "
                INSERT INTO {literature_id} (doi)
                VALUES ($1)
                ON CONFLICT (doi) DO NOTHING
                  "),
                  params = list(x)
                )
              }
            }

            })

#' insert_literature_screen_JuJu
#'
#' @export
setMethod(f="insert_literature_screen_JuJu",
          signature=signature(database="DataBaseJuJu"),
          definition = function(database,
                                literature_df,
                                table_name,
                                ...){

            table_id <- paste0(
              DBI::dbQuoteIdentifier(database@dbconnection, "literatureJuJu"),
              ".",
              DBI::dbQuoteIdentifier(database@dbconnection, table_name))

            for (i in seq_len(nrow(literature_df))) {

              DBI::dbExecute(database@dbconnection,
                             glue::glue("
                             INSERT INTO {table_id} (
                               doi,
                               title,
                               abstract
                             )
                             VALUES ($1, $2, $3)
                             ON CONFLICT (doi) DO NOTHING
                             "),
                            params = list(literature_df$doi[[i]],
                                          literature_df$title[[i]],
                                          literature_df$abstract[[i]])
                            )
            }

          })

#' build_bibliography_DataBaseJuJu
#'
#' @export
setMethod(f = "build_bibliography_DataBaseJuJu",
          signature = signature(database = "DataBaseJuJu"),
          definition = function(database,
                                bibliography_files,
                                ...){

            bib_na <- bibliography_files |>
              basename() |>
              tools::file_path_sans_ext()

            bib_list <- suppressWarnings(
              lapply(bibliography_files,
                               revtools::read_bibliography) |>
              setNames(bib_na)
              )

            lapply(bib_na,function(bib_name,bib_list,database){

              bib <- bib_list[[bib_name]] |>
                subset(!is.na(doi) & nzchar(doi))

              doi_ls <- bib$doi |>
                unlist() |>
                as.character()

              insert_literature_doi_JuJu(database = database,
                                         doi = doi_ls)

              create_screen_table_JuJu(database = database,
                                       table_name = bib_name,
                                       replace = TRUE)

              insert_literature_screen_JuJu(database = database,
                                            literature_df = bib,
                                            table_name = bib_name)

              },
              bib_list = bib_list,
              database = database)

            invisible(NULL)

          })

#' update_screen_flag
#'
#' @export
setMethod(f = "update_screen_flag",
          signature = signature(database="DataBaseJuJu"),
          definition = function(database,
                                screen_flag,
                                ...){})

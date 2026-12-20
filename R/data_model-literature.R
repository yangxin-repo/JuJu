#' @include data_model-utils_data_model.R
#' @include database-class_DataBaseJuJu.R
NULL

#' create_literature_table_JuJu
#'
#' @export
setMethod(f = "create_literature_table_JuJu",
          signature = signature(database="DataBaseJuJu"),
          definition = function(database,
                                force = FALSE,
                                force_verification = TRUE,
                                ...){

            create_table_JuJu(database = database,
                              schema_name = "literatureJuJu",
                              table_name = "literature",
                              cols_def = literature_table_cols(),
                              force = force,
                              force_verification = force_verification)

            invisible(NULL)

          })

#' create_screen_table_JuJu
#'
#' @export
setMethod(f = "create_screen_table_JuJu",
          signature = signature(database="DataBaseJuJu"),
          definition = function(database,
                                table_name,
                                force = FALSE,
                                force_verification = TRUE,
                                ...){


            refer_id <- paste0(
              DBI::dbQuoteIdentifier(database@dbconnection, "literatureJuJu"),
              ".",
              DBI::dbQuoteIdentifier(database@dbconnection, "literature")
            )

            create_table_JuJu(database = database,
                              schema_name = "literatureJuJu",
                              table_name = table_name,
                              cols_def = screen_table_cols(refer_id),
                              force = force,
                              force_verification = force_verification)

          })

#' insert_literature_doi_JuJu
#'
#' @export
setMethod(f="insert_literature_doi_JuJu",
          signature=signature(database="DataBaseJuJu"),
          definition = function(database,
                                doi,
                                literature_type=NULL,
                                ...){

            table_exists <- DBI::dbExistsTable(
              database@dbconnection,
              DBI::Id(
                schema = "literatureJuJu",
                table = "literature"
              )
            )

            if (!table_exists) {

              create_literature_table_JuJu(database = database)

            }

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

            if ((!is.null(literature_type)) &&
                !is.null(names(literature_type))) {

              total_doi <- liter_tbl |>
                dplyr::select(doi) |>
                unlist() |>
                as.character()

              validated_doi <- total_doi[total_doi %in% names(literature_type)]

              for (x in validated_doi) {

                DBI::dbExecute(
                  database@dbconnection,
                  glue::glue(
                    "
                      UPDATE {literature_id}
                      SET literature_type = $1
                      WHERE doi = $2
                    "
                  ),
                  params = list(literature_type[x], x)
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
                               abstract,
                               literature_type
                             )
                             VALUES ($1, $2, $3, $4)
                             ON CONFLICT (doi) DO NOTHING
                             "),
                             params = list(literature_df$doi[[i]],
                                           literature_df$title[[i]],
                                           literature_df$abstract[[i]],
                                           literature_df$literature_type[[i]])
              )
            }

          })

#' build_bibliography_DataBaseJuJu
#'
#' @export
setMethod(f = "build_bibliography_DataBaseJuJu",
          signature = signature(database = "DataBaseJuJu"),
          definition = function(database,
                                bibliography_files = NULL,
                                dataset = NULL,
                                ...){

            if (!xor(is.null(bibliography_files), is.null(dataset))) {
              stop(
                "Exactly one of `bibliography_files` and `dataset` must be non-NULL.",
                call. = FALSE
              )
            }

            if (is.null(bibliography_files)) {

              if (is.data.frame(dataset)) {

                dataset <- list(dataset)

              }

              if (!is.list(dataset) ||
                  !all(vapply(dataset, is.data.frame, logical(1)))) {
                stop(
                  "`dataset` must be a list of data.frames.",
                  call. = FALSE
                )
              }

              lapply(dataset, function(df){

                required_cols <- c("doi", "title", "abstract")

                missing_cols <- setdiff(required_cols, colnames(df))

                if (length(missing_cols) > 0) {
                  stop(
                    sprintf(
                      "dataset is missing required columns: %s",
                      paste(missing_cols, collapse = ", ")
                    ),
                    call. = FALSE
                  )
                }

              })

              if (is.null(names(dataset))) {

                tryCatch(
                  expr = {

                    table_names <- database@dbinformation$table$literatureJuJu

                  },
                  error = function(e){

                    database <- create_schema_JuJu(database = database,
                                                   schema_name = "literatureJuJu")

                    table_names <- character()

                  }
                )

                screen_table_nums <- as.integer(
                  sub(
                    "^screen_table_",
                    "",
                    grep("^screen_table_[0-9]+$", table_names, value = TRUE)
                  )
                )

                start_num <- if (length(screen_table_nums) == 0) {
                  1L
                } else {
                  max(screen_table_nums) + 1L
                }

                table_na <- paste0(
                  "screen_table_",
                  seq.int(start_num, length.out = length(dataset))
                )

                names(dataset) <- table_na

              }

              bib_na <- names(dataset)
              bib_list <- dataset

              bib_list <- lapply(names(bib_list), function(df_na){

                df <- bib_list[[df_na]]

                if (!"literature_type" %in% colnames(df)) {

                  df$literature_type <- NA

                }

                transfer_data_flag_character_to_number(df)

              }) |>
                setNames(names(bib_list))

            } else{

              bib_na <- bibliography_files |>
                basename() |>
                tools::file_path_sans_ext()

              bib_list <- suppressWarnings(
                lapply(bibliography_files,
                       revtools::read_bibliography) |>
                  setNames(bib_na)
              )

            }


            lapply(bib_na,function(bib_name,
                                   bib_list,
                                   database){

              bib <- bib_list[[bib_name]] |>
                subset(!is.na(doi)
                       & nzchar(doi))

              doi_ls <- bib$doi |>
                unlist() |>
                as.character()

              named_literature_type <- bib$literature_type |>
                unlist() |>
                setNames(doi_ls)

              insert_literature_doi_JuJu(database = database,
                                         doi = doi_ls,
                                         literature_type = named_literature_type)

              create_screen_table_JuJu(database = database,
                                       table_name = bib_name,
                                       force = TRUE,
                                       force_verification = FALSE)

              insert_literature_screen_JuJu(database = database,
                                            literature_df = bib,
                                            table_name = bib_name)

            },
            bib_list = bib_list,
            database = database)

            invisible(NULL)

          })

#' update_literature_table
#'
#' @export
setMethod(f = "update_literature_table",
          signature = signature(database="DataBaseJuJu"),
          definition = function(database,
                                doi,
                                aim_col,
                                value,
                                ...){

            table_id <- paste0(
              DBI::dbQuoteIdentifier(database@dbconnection, "literatureJuJu"),
              ".",
              DBI::dbQuoteIdentifier(database@dbconnection, "literature")
            )

            col_sql <-  DBI::dbQuoteIdentifier(database@dbconnection, aim_col)

            DBI::dbExecute(
              database@dbconnection,
              glue::glue("
              UPDATE {table_id}
              SET {col_sql} = $1,
                  updated_at = now()
              WHERE doi = $2
              "),
              params = list(
                as.integer(value),
                doi
              )
            )

            invisible(NULL)

          })

#' update_screen_table
#'
#' @export
setMethod(f = "update_screen_table",
          signature = signature(database="DataBaseJuJu"),
          definition = function(database,
                                table_name,
                                doi,
                                aim_col,
                                value,
                                ...){

            required_cols <- c("screening_reason_ai")

            if (aim_col %in% required_cols) {

              table_id <- paste0(
                DBI::dbQuoteIdentifier(database@dbconnection, "literatureJuJu"),
                ".",
                DBI::dbQuoteIdentifier(database@dbconnection, table_name)
              )

              col_sql <-  DBI::dbQuoteIdentifier(database@dbconnection, aim_col)

              DBI::dbExecute(
                database@dbconnection,
                glue::glue("
              UPDATE {table_id}
              SET {col_sql} = $1
              WHERE doi = $2
              "),
                params = list(
                  value,
                  doi
                )
              )

              invisible(NULL)

            } else {

              stop(glue::glue("aim_col must in {paste(required_cols,collapse=',')}."),
                   call. = FALSE)

            }

          })

#' create_literature_table_JuJu
#'
#' @export
setGeneric(name = "create_literature_table_JuJu",
           def = function(database,
                          force = FALSE,
                          force_verification = TRUE,
                          ...){
             standardGeneric("create_literature_table_JuJu")
           })

#' create_screen_table_JuJu
#'
#' @export
setGeneric(name = "create_screen_table_JuJu",
           def = function(database,
                          table_name,
                          force = FALSE,
                          force_verification = TRUE,
                          ...){
             standardGeneric("create_screen_table_JuJu")
           })

#' update_literature_table
#'
#' @export
setGeneric(name = "update_literature_table",
           def = function(database,
                          doi,
                          aim_col,
                          value,
                          ...){
             standardGeneric("update_literature_table")
           })

#' update_screen_table
#'
#' @export
setGeneric(name = "update_screen_table",
           def = function(database,
                          table_name,
                          doi,
                          aim_col,
                          value,
                          ...){
             standardGeneric("update_screen_table")
           })

#' insert_literature_doi_JuJu
#'
#' @export
setGeneric(name="insert_literature_doi_JuJu",
           def = function(database,
                          doi,
                          literature_type=NULL,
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
                          bibliography_files = NULL,
                          dataset = NULL,
                          ...){
             standardGeneric("build_bibliography_DataBaseJuJu")
           })

####
# screen_flag
# 1_: screen title
# 2_: screen abstract
# 3_: screen full text
# _0: not screen
# _1: selected
# _2: excluded
# _3: unknown

# screen_flag_ai
# _0: Not screened
# _1: Selected
# _2: Excluded
# _3: Unknown or uncertain

# literature_type
# 0: Not classified
# 1: Guideline / Consensus
# 2: Randomized Controlled Trial (RCT)
# 3: Cohort Study
# 4: Real-World Study
# 5: Case-Control Study
# 6: Case Report / Case Series
# 7: Basic Experimental Study
# 8: Narrative Review
# 9: Systematic Review / Meta-analysis
# 10: Bioinformatics Study
literature_table_cols <- function(){

  "(id BIGSERIAL PRIMARY KEY,
    doi TEXT NOT NULL UNIQUE,

    screen_flag SMALLINT NOT NULL DEFAULT 10,
    CHECK (
      screen_flag IN (
        10, 11, 12, 13,
        20, 21, 22, 23,
        30, 31, 32, 33
      )
    ),

    screen_flag_ai SMALLINT NOT NULL DEFAULT 10,
    CHECK (
      screen_flag_ai IN (
        10, 11, 12, 13
      )
    ),

    literature_type SMALLINT NOT NULL DEFAULT 0,
    CHECK (
      literature_type IN (
        0,1, 2, 3, 4,5,6,7,8,9,10
      )
    ),

   created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
   updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),

   CONSTRAINT doi_screen_flag UNIQUE (doi, screen_flag,screen_flag_ai,literature_type))"

}

screen_table_cols <- function(refer_id){

  glue::glue(
  "(id BIGSERIAL PRIMARY KEY,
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

    screen_flag_ai SMALLINT NOT NULL DEFAULT 10,
    CHECK (
      screen_flag_ai IN (
        10, 11, 12, 13
      )
    ),

    screening_reason_ai TEXT,

    literature_type SMALLINT NOT NULL DEFAULT 0,
    CHECK (
      literature_type IN (
        0,1, 2, 3, 4,5,6,7,8,9,10
      )
    ),

   CONSTRAINT fk_literature_doi_flag
   FOREIGN KEY (doi, screen_flag,screen_flag_ai,literature_type)
   REFERENCES {refer_id}(doi, screen_flag,screen_flag_ai,literature_type)
   ON DELETE CASCADE
   ON UPDATE CASCADE)"
  )

}

#' transfer_data_flag_number_to_character
#' @export
transfer_data_flag_number_to_character <- function(df){

  df <- tryCatch(
    expr = {
      df |>
        dplyr::mutate(
          "screen_flag" := dplyr::case_when(
            screen_flag == 10 ~ "not screening-title",
            screen_flag == 11 ~ "selected-title",
            screen_flag == 12 ~ "excluded-title",
            screen_flag == 13 ~ "unknown-title",
            screen_flag == 20 ~ "not screening-abstract",
            screen_flag == 21 ~ "selected-abstract",
            screen_flag == 22 ~ "excluded-abstract",
            screen_flag == 23 ~ "unknown-abstract",
            screen_flag == 30 ~ "not screening-full_text",
            screen_flag == 31 ~ "selected-full_text",
            screen_flag == 32 ~ "excluded-full_text",
            screen_flag == 33 ~ "unknown-full_text"
          )
        )
    },
    error = function(e){
      df
    }
  )

  df <- tryCatch(
    expr = {
      df |>
        dplyr::mutate(
          "screen_flag_ai" := dplyr::case_when(
            screen_flag_ai == 10 ~ "Not screened",
            screen_flag_ai == 11 ~ "Selected",
            screen_flag_ai == 12 ~ "Excluded",
            screen_flag_ai == 13 ~ "Unknown or uncertain"
          )
        )
    },
    error = function(e){
      df
    }
  )

  df <- tryCatch(
    expr = {
      df |>
        dplyr::mutate(
          "literature_type" := dplyr::case_when(
            literature_type == 0 ~ "Not classified",
            literature_type == 1 ~ "Guideline / Consensus",
            literature_type == 2 ~ "Randomized Controlled Trial (RCT)",
            literature_type == 3 ~ "Cohort Study",
            literature_type == 4 ~ "Real-World Study",
            literature_type == 5 ~ "Case-Control Study",
            literature_type == 6 ~ "Case Report / Case Series",
            literature_type == 7 ~ "Basic Experimental Study",
            literature_type == 8 ~ "Narrative Review",
            literature_type == 9 ~ "Systematic Review / Meta-analysis",
            literature_type == 10 ~ "Bioinformatics Study"
          )
        )
    },
    error = function(e){
      df
    }
  )

  return(df)

}

#' transfer_data_flag_character_to_number
#' @export
transfer_data_flag_character_to_number <- function(df){

  df <- tryCatch(
    expr = {
      df |>
        dplyr::mutate(
          "screen_flag" := dplyr::case_when(
            screen_flag == "not screening-title" ~ 10,
            screen_flag == "selected-title" ~ 11,
            screen_flag == "excluded-title" ~ 12,
            screen_flag == "unknown-title" ~ 13,
            screen_flag == "not screening-abstract" ~ 20,
            screen_flag == "selected-abstract" ~ 21,
            screen_flag == "excluded-abstract" ~ 22,
            screen_flag == "unknown-abstract" ~ 23,
            screen_flag == "not screening-full_text" ~ 30,
            screen_flag == "selected-full_text" ~ 31,
            screen_flag == "excluded-full_text" ~ 32,
            screen_flag == "unknown-full_text" ~ 33
          )
        )
    },
    error = function(e){
      df
    }
  )

  df <- tryCatch(
    expr = {
     df |>
        dplyr::mutate(
          "screen_flag_ai" := dplyr::case_when(
            screen_flag_ai == "Not screened" ~ 10,
            screen_flag_ai == "Selected" ~ 11,
            screen_flag_ai == "Excluded" ~ 12,
            screen_flag_ai == "Unknown or uncertain" ~ 13
          )
        )
    },
    error = function(e){
      df
    }
  )

  df <- tryCatch(
    expr = {
      df |>
        dplyr::mutate(
          "literature_type" := dplyr::case_when(
            literature_type == NA ~ 0,
            literature_type == "Not classified" ~ 0,
            literature_type == "Guideline / Consensus" ~ 1,
            literature_type == "Randomized Controlled Trial (RCT)" ~ 2,
            literature_type == "Cohort Study" ~ 3,
            literature_type == "Real-World Study" ~ 4,
            literature_type == "Case-Control Study" ~ 5,
            literature_type == "Case Report / Case Series" ~ 6,
            literature_type == "Basic Experimental Study" ~ 7,
            literature_type == "Narrative Review" ~ 8,
            literature_type == "Systematic Review / Meta-analysis" ~ 9,
            literature_type == "Bioinformatics Study" ~ 10
          )
        )
    },
    error = function(e){
      df
    }
  )

  return(df)

}

#' transfer_data_flag_for_screen
#' @export
transfer_data_flag_for_screen <- function(df){

  df$screened_abstracts <- NA

  df$screened_titles <- NA

  df <- tryCatch(
    expr = {
      df |>
        dplyr::mutate(
          "screened_abstracts" := dplyr::case_when(
            screen_flag == 10 ~ NA,
            screen_flag == 11 ~ NA,
            screen_flag == 12 ~ NA,
            screen_flag == 13 ~ NA,
            screen_flag == 20 ~ NA,
            screen_flag == 21 ~ "selected",
            screen_flag == 22 ~ "excluded",
            screen_flag == 23 ~ "unknown",
            screen_flag == 30 ~ NA,
            screen_flag == 31 ~ NA,
            screen_flag == 32 ~ NA,
            screen_flag == 33 ~ NA
          )
        )
    },
    error = function(e){
      df
    }
  )

  df <- tryCatch(
    expr = {
      df |>
        dplyr::mutate(
          "screened_titles" := dplyr::case_when(
            screen_flag == 10 ~ NA,
            screen_flag == 11 ~ "selected",
            screen_flag == 12 ~ "excluded",
            screen_flag == 13 ~ "unknown",
            screen_flag == 20 ~ NA,
            screen_flag == 21 ~ NA,
            screen_flag == 22 ~ NA,
            screen_flag == 23 ~ NA,
            screen_flag == 30 ~ NA,
            screen_flag == 31 ~ NA,
            screen_flag == 32 ~ NA,
            screen_flag == 33 ~ NA
          )
        )
    },
    error = function(e){
      df
    }
  )

  return(df)

}

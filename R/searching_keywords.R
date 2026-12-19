#'
#' HBOC <- c(
#'   "hereditary breast and ovarian cancer",
#'   "HBOC",
#'   "BRCA1",
#'   "BRCA2",
#'   "BRCA1/2",
#'   "breast cancer susceptibility gene 1",
#'   "breast cancer susceptibility gene 2"
#' )
#'
#' lynch <- c(
#'   "Lynch syndrome",
#'   "hereditary nonpolyposis colorectal cancer",
#'   "hereditary non-polyposis colorectal cancer",
#'   "HNPCC",
#'   "mismatch repair",
#'   "MMR",
#'   "MLH1",
#'   "MSH2",
#'   "MSH6",
#'   "PMS2",
#'   "EPCAM"
#' )
#'
#' lifraumeni <- c(
#'   "Li-Fraumeni syndrome",
#'   "Li Fraumeni syndrome",
#'   "Li-Fraumeni-like",
#'   "LFS",
#'   "TP53"
#' )
#'
#' peutz <- c(
#'   "Peutz-Jeghers syndrome",
#'   "Peutz Jeghers syndrome",
#'   "PJS",
#'   "STK11",
#'   "LKB1"
#' )
#'
#' pten <- c(
#'   "PTEN hamartoma tumor syndrome",
#'   "PTEN hamartoma tumour syndrome",
#'   "PHTS",
#'   "Cowden syndrome",
#'   "Cowden disease",
#'   "Bannayan-Riley-Ruvalcaba syndrome",
#'   "PTEN"
#' )
#'
#' ovarian <- c(
#'   "ovarian reserve",
#'   "ovarian function",
#'   "ovarian aging",
#'   "ovarian ageing",
#'   "ovarian insufficiency",
#'   "premature ovarian insufficiency",
#'   "diminished ovarian reserve",
#'   "anti-Mullerian hormone",
#'   "anti-Müllerian hormone",
#'   "AMH",
#'   "antral follicle count",
#'   "ovarian response",
#'   "ovarian stimulation",
#'   "oocyte yield",
#'   "oocyte retrieval",
#'   "oocyte extraction"
#' )
#'
#' fertility <- c(
#'   "fertility",
#'   "infertility",
#'   "fecundity",
#'   "reproduction",
#'   "reproductive",
#'   "family planning",
#'   "childbearing",
#'   "conception",
#'   "pregnancy",
#'   "pregnant",
#'   "pregnancies",
#'   "live birth",
#'   "live births",
#'   "pregnancy outcome",
#'   "maternal outcome",
#'   "offspring outcome",
#'   "reproductive outcome",
#'   "reproductive outcomes"
#' )
#'
#' art <- c(
#'   "assisted reproductive technology",
#'   "assisted reproduction",
#'   "IVF",
#'   "in vitro fertilization",
#'   "in vitro fertilisation",
#'   "ICSI",
#'   "intracytoplasmic sperm injection",
#'   "embryo transfer",
#'   "frozen embryo transfer"
#' )
#'
#' preservation <- c(
#'   "fertility preservation",
#'   "fertility preserving",
#'   "fertility-preserving",
#'   "fertility sparing",
#'   "fertility-sparing",
#'   "oocyte cryopreservation",
#'   "embryo cryopreservation",
#'   "ovarian tissue cryopreservation",
#'   "ovarian tissue transplantation",
#'   "egg freezing",
#'   "gonadotropin-releasing hormone agonist",
#'   "GnRH agonist",
#'   "GnRHa",
#'   "in vitro maturation",
#'   "IVM"
#' )
#'
#' genetic_testing <- c(
#'   "preimplantation genetic testing",
#'   "preimplantation genetic testing for monogenic disorders",
#'   "PGT",
#'   "PGT-M",
#'   "PGD",
#'   "preimplantation genetic diagnosis",
#'   "prenatal diagnosis",
#'   "prenatal testing",
#'   "vertical transmission"
#' )
#'
#' surgery <- c(
#'   "conservative treatment",
#'   "risk-reducing surgery",
#'   "risk reducing surgery",
#'   "prophylactic surgery",
#'   "risk-reducing salpingo-oophorectomy",
#'   "RRSO",
#'   "hysterectomy",
#'   "oophorectomy",
#'   "salpingo-oophorectomy"
#' )
#'
#'
#' disease_kws <- list("HBOC"=HBOC,
#'                     "lynch"=lynch,
#'                     "lifraumeni"=lifraumeni,
#'                     "peutz"=peutz,
#'                     "pten"=pten)
#'
#' content_kws <- list("ovarian"=ovarian,
#'                     "fertility"=fertility,
#'                     "art"=art,
#'                     "preservation"=preservation,
#'                     "genetic_testing"=genetic_testing,
#'                     "surgery"=surgery)
#'
#'
#' kws_pairs <- tidyr::expand_grid(x=disease_kws, y=content_kws) |>
#'   purrr::pmap(function(x, y) list(x, y)) |>
#'   setNames(
#'     tidyr::expand_grid(n1 = names(disease_kws),
#'                        n2 = names(content_kws)) |>
#'       tidyr::unite("pair_na", n1, n2, sep = "_", remove = FALSE) |>
#'       dplyr::pull(pair_na)
#'   )
#'
#' construct_query <- function(keywords,
#'                             repo){
#'
#'   if (is.list(keywords)) {
#'     if (repo == "scopus") {
#'       query <-   lapply(keywords,function(kws){
#'         paste0(
#'           'TITLE-ABS-KEY( "',
#'           paste(kws, collapse = '" OR "'),
#'           '")'
#'         )
#'       }) |>
#'         unlist() |>
#'         paste(collapse = " AND ")
#'     }
#'     if (repo == "pubmed") {
#'
#'       query <- lapply(keywords,function(kws){
#'
#'         kws <- paste0('"',kws,'"') |>
#'           paste0("[tiab]")
#'
#'         que <- paste0(
#'           '(',
#'           paste(kws,collapse = ' OR '),
#'           ')'
#'         )
#'       }) |>
#'         unlist() |>
#'         paste(collapse = " AND ") |>
#'         paste0(" AND English[la]")
#'
#'     }
#'
#'     if (repo == "WoS"){
#'
#'       field_block <- function(kws) {
#'         # phrase <- paste(kws, collapse = '" OR "')
#'         paste0(
#'           '(TI=("', phrase, '") OR AB=("', phrase, '") OR AK=("', phrase, '"))'
#'         )
#'       }
#'
#'       query <-   lapply(keywords,field_block) |>
#'         unlist() |>
#'         paste(collapse = " AND ")
#'     }
#'
#'   } else {
#'     query <- paste0(
#'       'TITLE-ABS-KEY( "',
#'       paste(keywords, collapse = '" OR "'),
#'       '")'
#'     )
#'   }
#'
#'   return(gsub("\\s+(OR|AND|NOT)\\s+", "\n\\1 ", query))
#'
#' }
#'
#' #' get the query file
#' #'
#' #' @export
#'
#' get_query_file <- function(save_path){
#'
#'   if (file.exists(save_path)) {
#'     file.remove(save_path)
#'   }
#'
#'   prs <- length(kws_pairs)
#'
#'   for (kw_name in names(kws_pairs)) {
#'
#'     kw <- kws_pairs[[kw_name]]
#'
#'     cat("Symbol:",
#'         kw_name,
#'         "(scopus)",
#'         "\n",
#'         file = save_path,
#'         append = TRUE)
#'
#'     cat(construct_query(kw,repo = "scopus"),
#'         "\n",
#'         "\n",
#'         file = save_path,
#'         append = TRUE)
#'
#'     cat("Symbol:",
#'         kw_name,
#'         "(pubmed)",
#'         "\n",
#'         file = save_path,
#'         append = TRUE)
#'
#'     cat(construct_query(kw,repo = "pubmed"),
#'         "\n",
#'         "\n",
#'         file = save_path,
#'         append = TRUE)
#'
#'     cat("Symbol:",
#'         kw_name,
#'         "(WoS)",
#'         "\n",
#'         file = save_path,
#'         append = TRUE)
#'
#'     cat(construct_query(kw,repo = "WoS"),
#'         "\n",
#'         "\n",
#'         file = save_path,
#'         append = TRUE)
#'
#'   }
#'
#' }
#'
#' #' load query
#' #'
#' #' @export
#' load_query <- function(load_path){
#'
#'   lines <- readLines(load_path, encoding = "UTF-8")
#'
#'   result <- list()
#'   current_symbol <- NULL
#'   current_query <- character()
#'
#'   for (line in lines) {
#'
#'     line <- trimws(line)
#'
#'     if (startsWith(line, "Symbol:")) {
#'
#'       if (!is.null(current_symbol)) {
#'         result[[current_symbol]] <- paste(current_query, collapse = "\n")
#'       }
#'
#'       current_symbol <- trimws(sub("^Symbol:\\s*", "", line))
#'       current_query <- character()
#'
#'     } else if (line == "") {
#'
#'       if (!is.null(current_symbol)) {
#'         result[[current_symbol]] <- paste(current_query, collapse = "\n")
#'         current_symbol <- NULL
#'         current_query <- character()
#'       }
#'
#'     } else if (!is.null(current_symbol)) {
#'
#'       current_query <- c(current_query, line)
#'     }
#'   }
#'
#'   if (!is.null(current_symbol)) {
#'     result[[current_symbol]] <- paste(current_query, collapse = "\n")
#'   }
#'
#'   return(result)
#'
#' }

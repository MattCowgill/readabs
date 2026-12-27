library(readabs)

wpi_url <- "http://ausstats.abs.gov.au/servlet/TSSearchServlet?catno=6345.0&pg=1&ttitle=1"

test_that("WPI XML page is a data.frame with expected column names", {
  skip_on_cran()
  skip_if_offline()
  check_abs_connection()

  wpi_1_xml <- get_xml_dfs(wpi_url)

  expect_is(wpi_1_xml, "data.frame")
  expect_equal(colnames(wpi_1_xml)[1], "ProductNumber")
  expect_length(wpi_1_xml, 18)
  expect_gt(nrow(wpi_1_xml), 26)
})

test_that("read_abs() downloads, imports, and tidies a data frame", {
  skip_on_cran()
  skip_if_offline()
  check_abs_connection()

  wpi_1 <- read_abs("6345.0",
    tables = "1", retain_files = FALSE,
    check_local = FALSE, path = tempdir()
  )

  expect_is(wpi_1, "tbl")
  expect_length(wpi_1, 12)
  expect_gt(nrow(wpi_1), 2400)
  expect_is(wpi_1$date, "Date")
  expect_is(wpi_1$series, "character")
  expect_is(wpi_1$value, "numeric")
  expect_lt(Sys.Date() - max(wpi_1$date), 180)
})

test_that("read_abs() gets a whole catalogue number", {
  skip_on_cran()
  skip_if_offline()
  check_abs_connection()

  wpi <- read_abs("6345.0", retain_files = FALSE, check_local = FALSE, path = tempdir())

  expect_is(wpi, "tbl")
  expect_length(wpi, 12)
  expect_gt(nrow(wpi), 34000)
})

test_that("read_abs() works when retain_files = FALSE", {
  skip_on_cran()
  skip_if_offline()
  check_abs_connection()

  wpi_7 <- read_abs("6345.0",
    tables = "7a", retain_files = FALSE, check_local = F,
    path = tempdir()
  )

  expect_is(wpi_7, "tbl")
})

test_that("read_abs() works with series ID(s)", {
  skip_on_cran()
  skip_if_offline()
  check_abs_connection()

  lfs_2 <- read_abs(series_id = c("A84423071L", "A84423141J"), retain_files = FALSE, check_local = F, path = tempdir())

  expect_is(lfs_2, "tbl")
  expect_length(unique(lfs_2$series), 2)
  expect_match(unique(lfs_2$series)[1], "Employed total ;  > Males ;")
  expect_match(unique(lfs_2$series)[2], "Employed total ;  > Females ;")
  expect_length(lfs_2, 12)

  lfs_wrapper <- read_abs_series(series_id = c("A84423071L", "A84423141J"), retain_files = FALSE, check_local = F, path = tempdir())

  expect_identical(lfs_2, lfs_wrapper)
})



test_that("read_abs() returns appropriate errors and messages when given invalid input", {
  skip_on_cran()
  skip_if_offline()
  check_abs_connection()

  expect_error(read_abs(cat_no = NULL))
  expect_error(read_abs("6202.0", 1, retain_files = NULL, check_local = FALSE))
  expect_error(read_abs(cat_no = "6345.0", metadata = 1, check_local = FALSE))
  expect_error(read_abs(cat_no = "6345.0", series_id = "foo", check_local = FALSE),
    regexp = "either.*cat_no.*series_id"
  )
})

test_that("read_abs() works with 'table 01' as well as 'table 1' filename structures", {
  skip_on_cran()
  skip_if_offline()
  check_abs_connection()

  const_df <- read_abs("8755.0", 1, retain_files = FALSE, check_local = FALSE, path = tempdir())
  const_df_2 <- read_abs("8755.0", "1", retain_files = FALSE, check_local = FALSE, path = tempdir())

  expect_is(const_df, "data.frame")
  expect_equal(const_df, const_df_2)
  expect_length(const_df, 12)
})

test_that("read_abs() returns an error when requesting non-existing cat_no", {
  skip_on_cran()
  skip_if_offline()
  check_abs_connection()

  expect_error(read_abs("9999.0"))
})


test_that("read_cpi() function downloads CPI index numbers", {
  skip_on_cran()
  skip_if_offline()
  check_abs_connection()

  cpi <- read_cpi()

  expect_is(cpi, "tbl")
  expect_length(cpi, 2)
  expect_is(cpi$date, "Date")
  expect_is(cpi$cpi, "numeric")

  latest_cpi_date <- cpi$date[cpi$date == max(cpi$date)]


  # Test that inflation over the most recent year is within expected bounds
  date_12m_before_latest <- as.POSIXlt(latest_cpi_date)
  date_12m_before_latest$year <- date_12m_before_latest$year - 1
  date_12m_before_latest <- as.Date(date_12m_before_latest)

  latest_annual_inflation <- (cpi$cpi[cpi$date == latest_cpi_date] /
    cpi$cpi[cpi$date == date_12m_before_latest]) - 1
  expect_gt(latest_annual_inflation, -.02)
  expect_lt(latest_annual_inflation, 0.1)

  # Test that default is quarterly
  expect_equal(min(cpi$date), as.Date("1948-09-01"))

  cpi_m <- read_cpi("monthly")
  expect_equal(min(cpi_m$date), as.Date("2024-04-01"))

})

test_that("read_cpi() returns appropriate errors", {
  skip_on_cran()
  skip_if_offline()
  check_abs_connection()

  expect_error(read_cpi(retain_files = NULL))
  expect_error(read_cpi(show_progress_bars = NULL))
})

test_that("3401.0 table 1 can be loaded", {
  skip_on_cran()
  skip_if_offline()
  check_abs_connection()
  expect_s3_class(read_abs("3401.0", "1"), "tbl_df")
})

test_that("previous vintages of time series can be loaded", {
  skip_on_cran()
  skip_if_offline()
  check_abs_connection()

  expect_s3_class(
    read_abs("6345.0", 1, release_date = "2020-03-01", check_local = F),
    "tbl_df"
  )

  expect_error(read_abs("6345.0", 1,
    release_date = "2020-03",
    check_local = F
  ))

  expect_error(read_abs("6345.0", 1,
    release_date = c("2020-03-01", "2020-06-01"),
    check_local = F
  ))
})

test_that("read_abs() falls back to table issue date when latest-release URL fails", {
  sample_xlsx <- testthat::test_path("..", "testdata", "6202021.xlsx")
  tmp_dir <- tempfile("readabs_fallback_")
  dir.create(tmp_dir, recursive = TRUE)
  on.exit(unlink(tmp_dir, recursive = TRUE), add = TRUE)

  mock_meta <- dplyr::tibble(
    ProductNumber = c("8501.0", "8501.0"),
    ProductTitle = c("Retail Trade, Australia", "Retail Trade, Australia"),
    ProductIssue = as.Date(c("2022-07-01", "2022-06-01")),
    ProductReleaseDate = as.Date(c("2022-08-29", "2022-08-03")),
    SeriesStart = as.Date(c("1982-04-01", "1982-04-01")),
    SeriesEnd = as.Date(c("2022-07-31", "2022-06-30")),
    TableTitle = c(
      "TABLE 1. Retail Turnover, By Industry Group",
      "TABLE 11. Retail Turnover, State by Industry Subgroup, Original"
    ),
    TableURL = c(
      "https://www.abs.gov.au/statistics/industry/retail-and-wholesale-trade/retail-trade-australia/latest-release/8501001.xlsx",
      "https://www.abs.gov.au/statistics/industry/retail-and-wholesale-trade/retail-trade-australia/latest-release/8501011.xlsx"
    ),
    TableOrder = c(1, 11),
    SeriesID = c("A3348573R", "A3348636C")
  )

  requested_urls <- character()
  testthat::local_mocked_bindings(
    check_abs_connection = function() invisible(TRUE),
    get_abs_xml_metadata = function(url) mock_meta,
    dl_file = function(url, destfile, quiet = TRUE, method = "auto") {
      requested_urls <<- c(requested_urls, url)
      if (grepl("latest-release/8501001\\.xlsx$", url)) {
        file.copy(sample_xlsx, destfile, overwrite = TRUE)
        return(0L)
      }
      if (grepl("jun-2022/8501011\\.xlsx$", url)) {
        file.copy(sample_xlsx, destfile, overwrite = TRUE)
        return(0L)
      }
      stop("cannot open URL '", url, "': HTTP status was '404 Not Found'")
    },
    .package = "readabs"
  )

  # Single staggered table falls back to jun-2022 with an informative message
  expect_message(
    res_single <- read_abs(
      "8501.0",
      tables = 11,
      path = tmp_dir,
      check_local = FALSE,
      retain_files = FALSE
    ),
    regexp = "jun-2022"
  )
  expect_s3_class(res_single, "tbl_df")
  expect_gt(nrow(res_single), 0)
  expect_true(any(grepl("jun-2022/8501011\\.xlsx$", requested_urls)))

  # Mixed request: table 1 uses latest-release while table 11 falls back to jun-2022
  requested_urls <- character()
  expect_message(
    res_mixed <- read_abs(
      "8501.0",
      tables = c(1, 11),
      path = tmp_dir,
      check_local = FALSE,
      retain_files = FALSE
    ),
    regexp = "jun-2022"
  )
  expect_s3_class(res_mixed, "tbl_df")
  expect_equal(sort(unique(res_mixed$table_no)), c("8501001", "8501011"))
  expect_false(any(grepl("8501001\\.xls$", requested_urls)))
})

test_that("read_abs() falls back to SeriesEnd and errors cleanly when all URLs fail", {
  sample_xlsx <- testthat::test_path("..", "testdata", "6202021.xlsx")
  tmp_dir <- tempfile("readabs_fallback_err_")
  dir.create(tmp_dir, recursive = TRUE)
  on.exit(unlink(tmp_dir, recursive = TRUE), add = TRUE)

  mock_meta <- dplyr::tibble(
    ProductNumber = "8501.0",
    ProductTitle = "Retail Trade, Australia",
    ProductIssue = as.Date(NA_character_),
    ProductReleaseDate = as.Date("2022-08-03"),
    SeriesStart = as.Date("1982-04-01"),
    SeriesEnd = as.Date("2022-06-30"),
    TableTitle = "TABLE 11. Retail Turnover, State by Industry Subgroup, Original",
    TableURL = "https://www.abs.gov.au/statistics/industry/retail-and-wholesale-trade/retail-trade-australia/latest-release/8501011.xlsx",
    TableOrder = 11,
    SeriesID = "A3348636C"
  )

  should_fail <- FALSE
  testthat::local_mocked_bindings(
    check_abs_connection = function() invisible(TRUE),
    get_abs_xml_metadata = function(url) mock_meta,
    dl_file = function(url, destfile, quiet = TRUE, method = "auto") {
      if (!should_fail && grepl("jun-2022/8501011\\.xlsx$", url)) {
        file.copy(sample_xlsx, destfile, overwrite = TRUE)
        return(0L)
      }
      stop("cannot open URL '", url, "': HTTP status was '404 Not Found'")
    },
    .package = "readabs"
  )

  expect_message(
    res_series_end <- read_abs(
      "8501.0",
      tables = 11,
      path = tmp_dir,
      check_local = FALSE,
      retain_files = FALSE
    ),
    regexp = "jun-2022"
  )
  expect_s3_class(res_series_end, "tbl_df")
  expect_gt(nrow(res_series_end), 0)

  should_fail <- TRUE
  expect_error(
    read_abs(
      "8501.0",
      tables = 11,
      path = tmp_dir,
      check_local = FALSE,
      retain_files = FALSE
    ),
    regexp = "does not appear to be valid"
  )
})

test_that("read_abs() sends one failed request for a release with only .xls files", {
  sample_xls <- testthat::test_path("..", "testdata", "6202021.xls")
  mock_meta <- dplyr::tibble(
    ProductNumber = "8501.0",
    ProductTitle = "Retail Trade, Australia",
    ProductIssue = as.Date("2018-06-01"),
    ProductReleaseDate = as.Date("2018-08-03"),
    SeriesStart = as.Date("1982-04-01"),
    SeriesEnd = as.Date("2018-06-30"),
    TableTitle = paste0("TABLE ", 1:3, ". Retail Turnover"),
    TableURL = paste0(
      "https://www.abs.gov.au/statistics/retail-trade-australia/latest-release/850100",
      1:3,
      ".xlsx"
    ),
    TableOrder = 1:3,
    SeriesID = c("A3348573R", "A3348636C", "A3348585X")
  )

  requested_files <- character()
  testthat::local_mocked_bindings(
    check_abs_connection = function() invisible(TRUE),
    get_abs_xml_metadata = function(url) mock_meta,
    dl_file = function(url, destfile, quiet = TRUE, method = "auto") {
      requested_files <<- c(requested_files, basename(url))
      if (grepl("\\.xlsx$", url)) {
        stop("cannot open URL '", url, "': HTTP status was '404 Not Found'")
      }
      file.copy(sample_xls, destfile, overwrite = TRUE)
      return(0L)
    },
    .package = "readabs"
  )

  res <- read_abs(
    "8501.0",
    release_date = "2018-06-01",
    path = tempfile("readabs_xls_"),
    check_local = FALSE,
    retain_files = FALSE
  )
  expect_equal(sort(unique(res$table_no)), c("8501001", "8501002", "8501003"))
  expect_equal(
    requested_files,
    c("8501001.xlsx", "8501001.xls", "8501002.xls", "8501003.xls")
  )
})

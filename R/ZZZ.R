
.onLoad <- function(libname, pkgname) {

  # build python enviroment
  reticulate::py_require(packages = c("playwright"),
                         python_version = "3.12")

  # load Python as a module
  py_dir <- system.file("Python",
                        package = "JuJu")

  sys <- reticulate::import("sys", convert = FALSE)
  sys$path$insert(0L, dirname(py_dir))

  #load browser_control.py
  system.file("Python",
              "browser_control.py",
              package = "JuJu") |>
    reticulate::source_python()

}


tryCatch(
  expr = {

    UV_DEFAULT_INDEX <- Sys.getenv("UV_DEFAULT_INDEX")

  },
  error = function(e){
    message(
      "Failed to set UV_DEFAULT_INDEX: ",
      conditionMessage(e)
    )
  }
)

tryCatch(
  expr = {

    RENV_PROJECT <- Sys.getenv("RENV_PROJECT")

    source(
      file.path(RENV_PROJECT, "renv", "activate.R"),
      local = FALSE
    )

  },
  error = function(e){
    message(
      "Failed to set RENV_PROJECT: ",
      conditionMessage(e)
    )
  }
)

options(
  JuJu.task_config_path = JuJu::get_command_startup_arg("--task_config_path")
)

mcptools::mcp_server(tools = JuJu::get_JuJu_mcp_tools_screen_tasks_generate())


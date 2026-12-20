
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

# args <- c(
#   "--workdir",
#   "C:/Users/test/project",
#   "--screening-config",
#   r"(C:\Users\91085\WorkBuddy AI\task_generation_test\screen_config.json)",
#   "--task_config_path",
#   r"(C:\Users\91085\WorkBuddy AI\task_generation_test\task_list_20261220.json)"
# )

options(
  JuJu.screening_config_path = JuJu::get_command_startup_arg("--screening-config"),
  JuJu.task_config_path = JuJu::get_command_startup_arg("--task_config_path")
)

mcptools::mcp_server(tools = JuJu::get_JuJu_mcp_tools_screen_pipeline())

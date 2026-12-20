
Sys.setenv( UV_DEFAULT_INDEX = "https://pypi.tuna.tsinghua.edu.cn/simple")
setwd(r"(C:\Users\91085\R_Project\review_searching)")
source(r"(C:\Users\91085\R_Project\review_searching\renv\activate.R)")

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

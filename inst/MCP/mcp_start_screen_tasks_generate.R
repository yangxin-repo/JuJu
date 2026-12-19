Sys.setenv( UV_DEFAULT_INDEX = "https://pypi.tuna.tsinghua.edu.cn/simple")
setwd(r"(C:\Users\91085\R_Project\review_searching)")
source(r"(C:\Users\91085\R_Project\review_searching\renv\activate.R)")
mcptools::mcp_server(tools = JuJu::get_JuJu_mcp_tools_screen_tasks_generate())

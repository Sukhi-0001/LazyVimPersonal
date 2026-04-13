return {
    {
        "searleser97/cpbooster.vim",
        -- This plugin doesn't have a setup() function, so we just load it
        lazy = false,
        init = function()
           -- print("-- CPBooster init --")
        end,
        config = function()
           -- print("-- CPBooster config --")
            -- Create the wrapper function
            local function cp_clone_bg(input_args)
                -- If input_args is empty, use Current Working Directory
                local raw_path = (input_args ~= "") and input_args or vim.fn.getcwd()

                -- Normalize fixes slashes for Windows/Linux
                local clean_path = vim.fs.normalize(raw_path)

                -- Build the command string
                local cmd = string.format("cpbooster clone --here")

                print("⏳ CPB: Cloning into " .. clean_path .. "...")

                -- Run in background using jobstart
                vim.fn.jobstart(
                    cmd,
                    {
                        cwd = clean_path,
                        detach = true, -- Prevents terminal windows from popping up on Windows
                        on_exit = function(_, exit_code)
                            if exit_code == 0 then
                                print("✅ CPB: Clone successful!")
                                vim.cmd("checktime") -- Refreshes file list in Neovim
                            else
                                print("❌ CPB: Clone failed (Exit code: " .. exit_code .. ")")
                            end
                        end
                    }
                )
            end

            -- 3. Register the Command
            -- nargs = "?" allows 0 or 1 argument
            -- complete = "dir" allows you to Tab-complete folder paths
            vim.api.nvim_create_user_command(
                "CPBClone",
                function(opts)
                    cp_clone_bg(opts.args)
                end,
                {
                    nargs = "?",
                    complete = "dir"
                }
            )
        end,
        build = function()
            print("--- CPBooster Build Started ---")
            -- Check if cpbooster is already installed in the system
            if vim.fn.executable("cpbooster") == 0 then
                print("CPBooster not found. Installing via npm...")
                -- Run the npm install command globally
                vim.fn.system("npm install -g cpbooster")
            end

            --Determine OS and set the correct config path
            local is_windows = vim.loop.os_uname().version:find("Windows")
            local home = is_windows and os.getenv("USERPROFILE") or os.getenv("HOME")
            local config_path = home .. "/cpbooster-config.json"
            config_path = vim.fs.normalize(config_path)

            --Initialize if file doesn't exist
            if vim.fn.filereadable(config_path) == 0 then
                vim.fn.system("cpbooster init")
            end

            --Read and Parse the JSON
            local f = io.open(config_path, "r")
            if not f then
                return
            end
            local raw_json = f:read("*all")
            f:close()

            -- Decode JSON string into a Lua Table
            local ok, config = pcall(vim.fn.json_decode, raw_json)
            if not ok then
                print("Error: Could not parse CPBooster JSON.")
                return
            end

            -- Modify the config
            config.port = "1327"
            config.cloneInCurrentDir = true

            -- Encode back to JSON and Save
            local out = io.open(config_path, "w")
            if out then
                -- Serialize Lua table back to a JSON string
                out:write(vim.fn.json_encode(config))
                out:close()
                print("CPBooster JSON successfully updated.")
            end
        end
    }
}

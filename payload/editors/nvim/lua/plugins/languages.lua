-- lua/plugins/languages.lua
-- The mega-file: Mason (Tool Management) + LSP Servers + Formatting (conform.nvim)
-- + Linting (nvim-lint) + Java/JDTLS Full Toolchain
-- All language-related intelligence lives here.

-- ─────────────────────────────────────────────
-- ◈ HELPER
--   Resolve paths inside Mason's package
--   directory
-- ─────────────────────────────────────────────
local function mason_path(...)
	return vim.fs.joinpath(vim.fn.stdpath("data"), "mason", "packages", ...)
end

local function glob(pattern)
	return vim.fn.glob(pattern, true, true)
end

-- ─────────────────────────────────────────────
-- ◈ JAVA
--   Debug & Test bundle resolution + Lombok +
--   Root detection + JDTLS
-- ─────────────────────────────────────────────
local function java_bundles()
	local bundles = {}
	vim.list_extend(
		bundles,
		glob(mason_path("java-debug-adapter", "extension", "server", "com.microsoft.java.debug.plugin-*.jar"))
	)

	local java_test_bundles = glob(mason_path("java-test", "extension", "server", "*.jar"))
	local excluded = {
		"com.microsoft.java.test.runner-jar-with-dependencies.jar",
		"jacocoagent.jar",
	}
	for _, jar in ipairs(java_test_bundles) do
		local fname = vim.fn.fnamemodify(jar, ":t")
		if not vim.tbl_contains(excluded, fname) then
			table.insert(bundles, jar)
		end
	end

	-- Spring Boot extension support (optional, uncomment when needed)
	-- local ok, spring_boot = pcall(require, "spring_boot")
	-- if ok and type(spring_boot.java_extensions) == "function" then
	--   vim.list_extend(bundles, spring_boot.java_extensions() or {})
	-- end

	return bundles
end

local function lombok_jar()
	local configured = vim.env.LOMBOK_JAR
	if configured and configured ~= "" and vim.uv.fs_stat(configured) then
		return configured
	end
	local bundled = mason_path("jdtls", "lombok.jar")
	return vim.uv.fs_stat(bundled) and bundled or nil
end

local function java_root(bufnr)
	local root = vim.fs.root(bufnr, { ".git", "mvnw", "gradlew" })
		or vim.fs.root(bufnr, {
			"pom.xml",
			"build.gradle",
			"build.gradle.kts",
			"settings.gradle",
			"settings.gradle.kts",
		})
	if not root then
		local fname = vim.api.nvim_buf_get_name(bufnr)
		if fname == "" or fname:match("^%w+://") then
			-- Buffer has no file or uses a non-file URI scheme (jdt://, jar://, etc.)
			return nil
		end
		root = vim.fn.fnamemodify(fname, ":p:h")
	end
	-- Normalize to an absolute path — never return "/" or "." to avoid
	-- generating a garbage workspace name that triggers JDTLS URI bugs
	root = vim.fs.normalize(root)
	if root == "/" or root == "." or root == "" then
		return nil
	end
	return root
end

local function ensure_jdtls_compat()
	local py = vim.fn.expand("~/.local/share/nvim/mason/packages/jdtls/bin/jdtls.py")
	if vim.fn.filereadable(py) == 1 then
		local lines = vim.fn.readfile(py)
		local modified = false
		for i, line in ipairs(lines) do
			if line:match("os%.execvp%(java_executable,%s*exec_args%)") then
				lines[i] = line:gsub(
					"os%.execvp%(java_executable,%s*exec_args%)",
					"os.execvp(java_executable, [java_executable] + exec_args)"
				)
				modified = true
			end
		end
		if modified then
			vim.fn.writefile(lines, py)
		end
	end
end

local function start_jdtls(bufnr)
	local existing = vim.lsp.get_clients({ bufnr = bufnr, name = "jdtls" })
	if #existing > 0 then
		return
	end

	local root = java_root(bufnr)
	if not root then
		return
	end

	ensure_jdtls_compat()

	local executable = vim.fn.exepath("jdtls")
	if executable == "" then
		vim.notify("jdtls is not installed; run :Mason", vim.log.levels.WARN)
		return
	end

	local normalized_root = vim.fs.normalize(root)
	local project = vim.fn.fnamemodify(normalized_root, ":t")
	local digest = vim.fn.sha256(normalized_root):sub(1, 12)
	local workspace = vim.fs.joinpath(vim.fn.stdpath("data"), "jdtls", "workspaces", project .. "-" .. digest)
	vim.fn.mkdir(workspace, "p")

	local cmd = {
		executable,
		"-data",
		workspace,
		"--jvm-arg=-Xms1g",
		"--jvm-arg=-Xmx4g",
		"--jvm-arg=-XX:+UseZGC",
	}

	local lombok = lombok_jar()
	if lombok then
		table.insert(cmd, "--jvm-arg=-javaagent:" .. lombok)
	end

	local jdtls = require("jdtls")
	local bundles = java_bundles()
	local extended = vim.deepcopy(jdtls.extendedClientCapabilities)
	extended.resolveAdditionalTextEditsSupport = true

	-- Use pcall to prevent crashes from server-side errors (e.g. JDTLS
	-- URI authority bug) that would otherwise trigger vim.lsp assert failures
	local ok, err = pcall(jdtls.start_or_attach, {
		cmd = cmd,
		root_dir = normalized_root,
		capabilities = require("blink.cmp").get_lsp_capabilities(),
		flags = { debounce_text_changes = 150 },
		handlers = {
			-- Silently handle server-side InternalErrors (e.g. "URI has an authority component")
			-- instead of letting them bubble up as assert failures
			["$/error"] = function() end,
		},
		settings = {
			java = {
				autobuild = { enabled = true },
				eclipse = { downloadSources = true },
				maven = { downloadSources = true },
				configuration = { updateBuildConfiguration = "interactive" },
				import = {
					gradle = { enabled = true, wrapper = { enabled = true } },
				},
				signatureHelp = { enabled = true },
				format = { enabled = true },
				references = { includeDecompiledSources = true },
				implementationsCodeLens = { enabled = true },
				referencesCodeLens = { enabled = true },
				completion = {
					favoriteStaticMembers = {
						"org.junit.jupiter.api.Assertions.*",
						"org.mockito.Mockito.*",
						"org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*",
						"org.springframework.test.web.servlet.result.MockMvcResultMatchers.*",
					},
					filteredTypes = { "com.sun.*", "java.awt.*", "jdk.*", "sun.*" },
				},
				sources = {
					organizeImports = { starThreshold = 9999, staticStarThreshold = 9999 },
				},
			},
		},
		init_options = {
			bundles = bundles,
			extendedClientCapabilities = extended,
		},
		on_attach = function(_, buffer)
			-- Java-specific keymaps (organize imports, extract variable/method, etc.)
			-- will be registered during the central keymaps phase.
			-- Available JDTLS actions for keymaps:
			--   jdtls.organize_imports
			--   jdtls.update_project_config
			--   jdtls.extract_variable
			--   jdtls.extract_method
			--   jdtls.test_class
			--   jdtls.test_nearest_method

			-- Setup DAP integration if debug bundles are available
			if #bundles > 0 then
				pcall(jdtls.setup_dap, { hotcodereplace = "auto" })
				pcall(require("jdtls.dap").setup_dap_main_class_configs)

				-- Add remote JVM attach configurations
				local ok_dap, dap = pcall(require, "dap")
				if ok_dap then
					dap.configurations.java = dap.configurations.java or {}
					local has_attach = false
					for _, c in ipairs(dap.configurations.java) do
						if c.name == "Attach to Remote JVM (port 5005)" then
							has_attach = true
							break
						end
					end
					if not has_attach then
						table.insert(dap.configurations.java, {
							type = "java",
							request = "attach",
							name = "Attach to Remote JVM (port 5005)",
							hostName = "127.0.0.1",
							port = 5005,
						})
						table.insert(dap.configurations.java, {
							type = "java",
							request = "attach",
							name = "Attach to Remote JVM (prompt host/port)",
							hostName = function()
								local host = vim.fn.input("Host [127.0.0.1]: ")
								return host ~= "" and host or "127.0.0.1"
							end,
							port = function()
								local p = vim.fn.input("Port [5005]: ")
								return p ~= "" and tonumber(p) or 5005
							end,
						})
					end
				end
			end
		end,
	})
	if not ok then
		vim.notify("JDTLS failed to start: " .. tostring(err), vim.log.levels.WARN)
	end
end

-- ─────────────────────────────────────────────
-- ◈ PLUGIN SPECIFICATIONS
-- ─────────────────────────────────────────────
return {
	-- ─────────────────────────────────────────────
	-- ◈ 1. MASON
	--   Universal Tool Installer (LSPs, DAPs,
	--   Formatters, Linters)
	--   Provides a visual UI (:Mason) to
	--   install/update/remove tools.
	-- ─────────────────────────────────────────────
	{
		"williamboman/mason.nvim",
		cmd = { "Mason", "MasonInstall", "MasonUpdate" },
		build = ":MasonUpdate",
		opts = {
			ui = {
				border = "single",
				icons = {
					package_installed = "✓",
					package_pending = "➜",
					package_uninstalled = "✗",
				},
			},
		},
	},

	-- ─────────────────────────────────────────────
	-- ◈ 2. MASON-LSPCONFIG
	--   Bridges Mason ↔ nvim-lspconfig
	--   Ensures Mason-installed servers are
	--   recognized by lspconfig.
	-- ─────────────────────────────────────────────
	{
		"williamboman/mason-lspconfig.nvim",
		dependencies = { "williamboman/mason.nvim" },
		opts = {
			automatic_enable = {
				exclude = { "jdtls" },
			},
		},
	},

	-- ─────────────────────────────────────────────
	-- ◈ 3. MASON-TOOL-INSTALLER
	--   Auto-install formatters, linters, DAPs
	--   Declaratively list tools here; Mason
	--   ensures they're installed.
	-- ─────────────────────────────────────────────
	{
		"WhoIsSethDaniel/mason-tool-installer.nvim",
		dependencies = { "williamboman/mason.nvim" },
		event = "VeryLazy",
		cmd = { "MasonToolsInstall", "MasonToolsUpdate" },
		config = function(_, opts)
			require("mason-tool-installer").setup(opts)
			vim.defer_fn(function()
				pcall(require("mason-tool-installer").run_on_start)
			end, 200)
		end,
		opts = {
			ensure_installed = {
				-- ── LSP Servers ────────────────────────────
				"lua-language-server", -- lua_ls (Neovim + Hyprland)
				-- "jdtls", -- Java / Spring Boot ==> Install it system wide using system package manager, since mason frequently points to outdated version which eclipse removes.
				"lemminx", -- XML / Maven POM
				"gopls", -- Go (Primary backend)
				"basedpyright", -- Python (Scripting & ricing)
				"ruff", -- Python linter + formatter
				"bash-language-server", -- Bash / Shell scripts
				"clangd", -- C / C++ (College / DS)
				"sqlls", -- SQL / Postgres
				"html-lsp", -- HTML
				"css-lsp", -- CSS
				"typescript-language-server", -- JavaScript / TypeScript (lightweight)
				"yaml-language-server", -- YAML (Docker Compose, Spring configs)
				"json-lsp", -- JSON
				"marksman", -- Markdown

				-- ── Formatters ─────────────────────────────
				"stylua", -- Lua formatter
				"shfmt", -- Bash formatter
				"prettierd", -- JS/TS/HTML/CSS/JSON/YAML/Markdown daemon
				"clang-format", -- C / C++ formatter
				"sql-formatter", -- SQL formatter

				-- ── Linters ────────────────────────────────
				"shellcheck", -- Bash linter (safety & best practices)
				"markdownlint-cli2", -- Markdown linter

				-- ── Debug Adapters (DAP) ───────────────────
				"java-debug-adapter", -- Java debugger
				"java-test", -- JUnit test runner
				"delve", -- Go debugger
				"debugpy", -- Python debugger
				"codelldb", -- C / C++ debugger

				-- ── Tools ──────────────────────────────────
				"vscode-spring-boot-tools", -- Spring Boot live symbols
			},
			auto_update = false,
			run_on_start = true,
		},
	},

	-- ─────────────────────────────────────────────
	-- ◈ 4. LAZYDEV
	--   Neovim Lua API types for lua_ls
	--   When editing Neovim config files, provides
	--   type info for vim.*, etc.
	-- ─────────────────────────────────────────────
	{
		"folke/lazydev.nvim",
		ft = "lua",
		opts = {
			library = {
				{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
			},
		},
	},

	-- ─────────────────────────────────────────────
	-- ◈ 5. NVIM-LSPCONFIG
	--   LSP Server Configuration
	--   Uses Neovim 0.11 native API:
	--   vim.lsp.config() + vim.lsp.enable()
	--   Diagnostics are styled with NvChad-inspired
	--   clean signs and borders.
	-- ─────────────────────────────────────────────
	{
		"neovim/nvim-lspconfig",
		event = { "BufReadPre", "BufNewFile" },
		dependencies = {
			"saghen/blink.cmp",
			"folke/lazydev.nvim",
			"williamboman/mason-lspconfig.nvim",
		},
		config = function()
			-- Register Hyprlang filetype
			vim.filetype.add({
				pattern = {
					[".*/hypr/.*%.conf"] = "hyprlang",
				},
			})

			-- Get blink.cmp capabilities for all servers
			local capabilities = require("blink.cmp").get_lsp_capabilities()

			-- ── Server Configurations ──────────
			-- Active LSP server configurations (managed via Mason packages above).
			-- Override per-server flags below or uncomment the custom template at the bottom.
			local hypr_stubs = "/usr/share/hypr/stubs"
			local lua_workspace_library = {
				vim.fn.expand("$VIMRUNTIME/lua"),
			}
			if vim.fn.isdirectory(hypr_stubs) == 1 then
				table.insert(lua_workspace_library, hypr_stubs)
			end

			-- =========================================================================
			-- ◈ LSP SERVER CONFIGURATION TEMPLATE & GUIDE
			-- Each server table under `servers` can define any of the following fields:
			--
			--   cmd = { "command_binary", "--flag" }
			--     -> Custom executable path and CLI arguments to start the language server.
			--        Useful for virtualenv binaries, custom wrappers, or passing debug flags.
			--
			--   settings = { [server_name] = { ... } }
			--     -> Server-specific settings (diagnostics, type checking, rule toggles, etc.).
			--        e.g., Python analysis mode, Go staticcheck, or Lua diagnostics globals.
			--
			--   init_options = { ... }
			--     -> Initialization options sent to the server during the LSP handshake.
			--        e.g., Ruff line length, Vue plugin options, or TypeScript plugins.
			--
			--   filetypes = { "python", "custom_ext" }
			--     -> Override which filetypes trigger and attach this language server.
			--
			--   root_markers = { ".git", "pyproject.toml", "package.json" }
			--     -> File or directory markers used to detect the project root directory.
			--
			--   single_file_support = true
			--     -> Whether to allow the server to run on standalone files without a root project.
			--
			--   capabilities = { ... }
			--     -> Client capabilities overrides (e.g. clangd utf-16 offsetEncoding).
			--
			--   on_attach = function(client, bufnr) ... end
			--     -> Buffer-local callback executed whenever this specific LSP server attaches.
			-- =========================================================================
			local servers = {
				lua_ls = {
					settings = {
						Lua = {
							completion = { callSnippet = "Replace" },
							diagnostics = { globals = { "vim", "Snacks", "hl" } },
							workspace = {
								checkThirdParty = false,
								library = lua_workspace_library,
							},
						},
					},
				},
				lemminx = {
					settings = {
						xml = {
							fileAssociations = {
								{ pattern = "pom.xml", systemId = "https://maven.apache.org/xsd/maven-4.0.0.xsd" },
							},
							validation = { enabled = true, schema = true },
						},
					},
				},
				gopls = {
					settings = {
						gopls = {
							analyses = { unusedparams = true, shadow = true },
							staticcheck = true,
							completeUnimported = true,
							usePlaceholders = true,
						},
					},
				},
				basedpyright = {
					settings = {
						basedpyright = {
							analysis = {
								typeCheckingMode = "standard",
								autoImportCompletions = true,
							},
						},
					},
				},
				ruff = {
					init_options = {
						settings = {
							lineLength = 180,
							configuration = {
								lint = {
									pycodestyle = {
										-- Allow SIM102 auto-fix on longer combined conditions; ruff_format wraps to 180 on save
										["max-line-length"] = 250,
									},
								},
							},
						},
					},
				},
				bashls = {
					-- cmd = { "bash-language-server", "start" },
					-- filetypes = { "sh", "bash" },
					-- settings = {
					-- 	bashIde = {
					-- 		globPattern = "*@(.sh|.inc|.bash|.command)",
					-- 	},
					-- },
				},
				clangd = {
					capabilities = { offsetEncoding = { "utf-16" } },
					-- cmd = { "clangd", "--background-index", "--clang-tidy", "--completion-style=detailed" },
					-- init_options = { fallbackFlags = { "-std=c++20" } },
				},
				sqlls = {
					-- cmd = { "sql-language-server", "up", "--method", "stdio" },
				},
				html = {
					-- filetypes = { "html", "htmldjango" },
				},
				cssls = {},
				ts_ls = {
					-- cmd = { "typescript-language-server", "--stdio" },
					-- filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
					-- settings = {
					-- 	typescript = {
					-- 		inlayHints = {
					-- 			includeInlayParameterNameHints = "all",
					-- 			includeInlayVariableTypeHints = true,
					-- 		},
					-- 	},
					-- },
				},
				yamlls = {
					settings = {
						yaml = {
							schemaStore = { enable = true },
						},
					},
				},
				jsonls = {
					-- settings = {
					-- 	json = {
					-- 		validate = { enable = true },
					-- 	},
					-- },
				},
				marksman = {},
				-- ── Custom / New LSP Server Template (uncomment to activate) ─────────
				-- ["custom_lsp"] = {
				-- 	cmd = { "my-lsp-binary", "--stdio" },
				-- 	filetypes = { "my_filetype" },
				-- 	root_markers = { ".git", "project.config" },
				-- 	settings = {
				-- 		my_lsp = {
				-- 			enableDiagnostics = true,
				-- 		},
				-- 	},
				-- },
			}

			-- Ensure jdtls is not managed by native lsp enable (managed exclusively by nvim-jdtls)
			vim.lsp.enable("jdtls", false)

			-- Register and enable all configured servers using Neovim 0.11 native API
			for name, server in pairs(servers) do
				server.capabilities = vim.tbl_deep_extend("force", {}, capabilities, server.capabilities or {})
				vim.lsp.config(name, server)
				vim.lsp.enable(name)
			end

			-- ── Diagnostics Configuration (NvChad-inspired) ────
			vim.diagnostic.config({
				virtual_text = {
					prefix = "■",
					spacing = 4,
				},
				severity_sort = true,
				signs = {
					text = {
						[vim.diagnostic.severity.ERROR] = " ",
						[vim.diagnostic.severity.WARN] = " ",
						[vim.diagnostic.severity.INFO] = " ",
						[vim.diagnostic.severity.HINT] = " ",
					},
				},
				underline = true,
				update_in_insert = false,
				float = {
					border = "single",
					source = "if_many",
					header = "",
					prefix = "",
				},
			})

			-- LSP keymaps (gd, grr, gri, K, <leader>ca, <leader>cr, etc.)
			-- will be registered during the central keymaps phase.
		end,
	},

	-- ─────────────────────────────────────────────
	-- ◈ 6. NVIM-JDTLS
	--   Full Java/Spring Boot Toolchain
	--   Eclipse JDTLS with Lombok, debug adapter,
	--   test runner, and Spring Boot.
	-- ─────────────────────────────────────────────
	{
		"mfussenegger/nvim-jdtls",
		ft = "java",
		dependencies = {
			"mfussenegger/nvim-dap",
			"saghen/blink.cmp",
			"williamboman/mason.nvim",
		},
		config = function()
			local group = vim.api.nvim_create_augroup("java-jdtls", { clear = true })
			vim.api.nvim_create_autocmd("FileType", {
				group = group,
				pattern = "java",
				callback = function(args)
					start_jdtls(args.buf)
				end,
			})

			-- If we opened a Java file directly, start immediately
			if vim.bo.filetype == "java" then
				start_jdtls(vim.api.nvim_get_current_buf())
			end
		end,
	},

	-- ─────────────────────────────────────────────
	-- ◈ 7. CONFORM.NVIM
	--   Code Formatting Engine
	--   Format-on-save with LSP fallback. Add
	--   formatters per-language here.
	-- ─────────────────────────────────────────────
	{
		"stevearc/conform.nvim",
		event = { "BufReadPre", "BufNewFile" },
		cmd = "ConformInfo",
		config = function()
			require("conform").setup({
				notify_on_error = true,
				notify_no_formatters = false,
				formatters_by_ft = {
					lua = { "stylua" },
					go = { "gofmt", "goimports" },
					python = { "ruff_organize_imports", "ruff_format" },
					c = { "clang-format" },
					cpp = { "clang-format" },
					sh = { "shfmt" },
					bash = { "shfmt" },
					sql = { "sql_formatter" },
					javascript = { "prettierd", "prettier", stop_after_first = true },
					typescript = { "prettierd", "prettier", stop_after_first = true },
					html = { "prettierd", "prettier", stop_after_first = true },
					css = { "prettierd", "prettier", stop_after_first = true },
					json = { "prettierd", "prettier", stop_after_first = true },
					jsonc = { "prettierd", "prettier", stop_after_first = true },
					yaml = { "prettierd", "prettier", stop_after_first = true },
					markdown = { "prettierd", "prettier", stop_after_first = true },
				},
				default_format_opts = { lsp_format = "fallback" },
				-- =========================================================================
				-- ◈ FORMATTER CLI CONFIGURATION TEMPLATE & GUIDE
				-- Customize command-line behavior, arguments, and paths for any formatter:
				--
				--   append_args = { "--flag", "value" }
				--     -> Appends flags AFTER the formatter's default subcommand and args.
				--        Use for CLI tools with subcommands: ruff format ... [append_args here]
				--
				--   prepend_args = { "--flag", "value" }
				--     -> Prepends flags BEFORE default args.
				--        Use for tools where options precede files: clang-format [prepend_args] file
				--
				--   command = "custom_path_or_bin"
				--     -> Explicitly point to a specific binary (e.g. within a python venv or nix path).
				--
				--   args = { "subcmd", "--flag", "$FILENAME" }
				--     -> Completely replaces all arguments passed to the formatter command.
				--
				--   env = { VAR = "value" }
				--     -> Injects custom environment variables when running the formatter process.
				--
				--   condition = function(self, ctx) return true end
				--     -> Predicate function; only runs the formatter when returning true.
				-- =========================================================================
				formatters = {
					["clang-format"] = {
						prepend_args = { "--style={BasedOnStyle: LLVM, IndentWidth: 4, TabWidth: 4, UseTab: Never}" },
					},
					["ruff_format"] = {
						append_args = { "--line-length", "180" },
					},
					-- ── Additional Common Formatter Overrides (uncomment to customize) ──
					-- ["prettierd"] = {
					-- 	-- Append custom flags passed to prettierd:
					-- 	-- append_args = { "--tab-width", "4", "--single-quote" },
					-- 	-- env = { PRETTIERD_DEFAULT_CONFIG = vim.fn.expand("~/.prettierrc.json") },
					-- },
					-- ["shfmt"] = {
					-- 	-- Indent with 4 spaces (-i 4), binary operators at start of line (-bn), case indent (-ci):
					-- 	-- prepend_args = { "-i", "4", "-ci", "-bn" },
					-- },
					-- ["stylua"] = {
					-- 	-- prepend_args = { "--indent-type", "Spaces", "--indent-width", "2" },
					-- },
				},
				format_on_save = {
					timeout_ms = 500,
					lsp_fallback = true,
				},
			})
		end,
	},

	-- ─────────────────────────────────────────────
	-- ◈ 8. NVIM-LINT
	--   Asynchronous Linting Engine
	--   Runs linters on save/enter/leave-insert.
	--   Complements conform.nvim.
	-- ─────────────────────────────────────────────
	{
		"mfussenegger/nvim-lint",
		event = { "BufReadPost", "BufNewFile" },
		config = function()
			local lint = require("lint")

			lint.linters_by_ft = {
				bash = { "shellcheck" },
				sh = { "shellcheck" },
				markdown = { "markdownlint-cli2" },
			}

			local lint_augroup = vim.api.nvim_create_augroup("nvim-lint", { clear = true })
			vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
				group = lint_augroup,
				callback = function()
					if vim.bo.modifiable then
						lint.try_lint()
					end
				end,
			})
		end,
	},
}

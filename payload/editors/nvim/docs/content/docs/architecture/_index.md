---
weight: 100
title: "Architecture & Core"
description: "Startup bootstrap (init.lua), Neovim 0.12+ Tree-sitter shims, core editor options, remote clipboard, and lifecycle autocommands."
icon: "memory"
date: "2026-12-07T08:00:00Z"
lastmod: "2026-12-07T08:00:00Z"
draft: false
---

The foundational tier initializes bytecode caching (`vim.loader`), establishes global `<Space>` leader keys, patches Neovim 0.12+ Tree-sitter directives and `"except*"` queries, configures uniform single borders and 4-space indentation, and registers 7 isolated augroups.

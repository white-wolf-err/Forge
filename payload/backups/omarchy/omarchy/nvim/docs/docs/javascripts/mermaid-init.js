// Mermaid Loader for PyMdown SuperFences (supports all 4 Material palettes & instant nav)
function getMermaidThemeConfig(scheme) {
  if (scheme === "catppuccin") {
    return {
      theme: "dark",
      themeVariables: {
        darkMode: true,
        background: "#1e1e2e",
        primaryColor: "#181825",
        primaryTextColor: "#cdd6f4",
        primaryBorderColor: "#cba6f7",
        lineColor: "#89b4fa",
        secondaryColor: "#11111b",
        tertiaryColor: "#313244"
      }
    };
  }
  if (scheme === "osakajade") {
    return {
      theme: "dark",
      themeVariables: {
        darkMode: true,
        background: "#141b18",
        primaryColor: "#1b2622",
        primaryTextColor: "#c6d5cf",
        primaryBorderColor: "#48b884",
        lineColor: "#56d4b2",
        secondaryColor: "#0d1210",
        tertiaryColor: "#24332e"
      }
    };
  }
  if (scheme === "default") {
    return {
      theme: "neutral",
      themeVariables: {
        darkMode: false,
        background: "#ffffff",
        primaryColor: "#f4f5f8",
        primaryTextColor: "#1e2029",
        primaryBorderColor: "#3b82f6",
        lineColor: "#2563eb",
        secondaryColor: "#f6f8fa",
        tertiaryColor: "#e8ebf0"
      }
    };
  }
  return {
    theme: "dark",
    themeVariables: {
      darkMode: true,
      background: "#1a1b26",
      primaryColor: "#24283b",
      primaryTextColor: "#c0caf5",
      primaryBorderColor: "#7aa2f7",
      lineColor: "#7aa2f7",
      secondaryColor: "#16161e",
      tertiaryColor: "#292e42"
    }
  };
}

function renderMermaidDiagrams() {
  if (typeof mermaid === "undefined") return;

  const scheme = document.body.getAttribute("data-md-color-scheme") || "slate";
  const cfg = getMermaidThemeConfig(scheme);

  mermaid.initialize({
    startOnLoad: false,
    theme: cfg.theme,
    securityLevel: "loose",
    themeVariables: cfg.themeVariables,
    fontFamily: "Inter, -apple-system, sans-serif"
  });

  const elements = document.querySelectorAll("pre.mermaid, .mermaid");
  elements.forEach((el) => {
    if (!el.dataset.mermaidSrc) {
      const code = el.querySelector("code");
      el.dataset.mermaidSrc = (code ? code.textContent : el.textContent) || "";
    }
    el.removeAttribute("data-processed");
    el.textContent = el.dataset.mermaidSrc;
  });

  if (elements.length > 0) {
    mermaid.run({ nodes: elements });
  }
}

document.addEventListener("DOMContentLoaded", () => {
  renderMermaidDiagrams();

  const observer = new MutationObserver(() => {
    renderMermaidDiagrams();
  });
  observer.observe(document.body, {
    attributes: true,
    attributeFilter: ["data-md-color-scheme"]
  });
});

if (typeof document$ !== "undefined") {
  document$.subscribe(() => {
    renderMermaidDiagrams();
  });
}

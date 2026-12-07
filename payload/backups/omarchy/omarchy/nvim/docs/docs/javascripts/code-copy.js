// Robust Universal Code Copy Button (Works on http:// and file://)
function setupCodeCopyButtons() {
  document.querySelectorAll(".highlight").forEach((block) => {
    // Avoid double injection
    if (block.querySelector(".custom-copy-btn")) return;

    const btn = document.createElement("button");
    btn.className = "custom-copy-btn";
    btn.type = "button";
    btn.title = "Copy to clipboard";
    btn.innerHTML = `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="9" y="9" width="13" height="13" rx="2" ry="2"></rect><path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"></path></svg><span>Copy</span>`;

    btn.addEventListener("click", () => {
      // Find code text
      const codeEl = block.querySelector("pre > code") || block.querySelector("pre");
      if (!codeEl) return;
      
      // Extract clean text (strip line numbers if separate)
      let textToCopy = "";
      const lines = codeEl.querySelectorAll(".normal, .linenos");
      if (lines.length > 0) {
        // Line numbers exist; extract only code tokens
        const clones = codeEl.cloneNode(true);
        clones.querySelectorAll(".normal, .linenos").forEach(l => l.remove());
        textToCopy = clones.innerText || clones.textContent;
      } else {
        textToCopy = codeEl.innerText || codeEl.textContent;
      }

      // Copy with fallback
      if (navigator.clipboard && window.isSecureContext) {
        navigator.clipboard.writeText(textToCopy).then(showSuccess).catch(fallbackCopy);
      } else {
        fallbackCopy();
      }

      function fallbackCopy() {
        const textarea = document.createElement("textarea");
        textarea.value = textToCopy;
        textarea.style.position = "fixed";
        textarea.style.opacity = "0";
        document.body.appendChild(textarea);
        textarea.select();
        try {
          document.execCommand("copy");
          showSuccess();
        } catch (err) {
          console.error("Copy failed:", err);
        }
        document.body.removeChild(textarea);
      }

      function showSuccess() {
        btn.classList.add("copied");
        btn.innerHTML = `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="#9ece6a" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"></polyline></svg><span>Copied!</span>`;
        setTimeout(() => {
          btn.classList.remove("copied");
          btn.innerHTML = `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="9" y="9" width="13" height="13" rx="2" ry="2"></rect><path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"></path></svg><span>Copy</span>`;
        }, 2000);
      }
    });

    block.style.position = "relative";
    block.appendChild(btn);
  });
}

document.addEventListener("DOMContentLoaded", setupCodeCopyButtons);

// Re-run on instant navigation
const navObserver = new MutationObserver(() => {
  setupCodeCopyButtons();
});
navObserver.observe(document.body, { childList: true, subtree: true });

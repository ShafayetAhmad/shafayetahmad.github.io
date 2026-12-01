/* Research note pages: copy buttons, citation date, table of contents and
   maths (KaTeX). Loaded only on note pages; KaTeX loads only when the note
   has maths. Mermaid diagrams are handled site-wide by assets/js/_main.js. */
(function () {
  "use strict";

  var KATEX = "https://cdn.jsdelivr.net/npm/katex@0.19.1/dist/";
  var KATEX_SRI = {
    css: "sha384-WwGtaC6ywCHxA5cstpj/3+xIZvTez8dq2IcBQaXRkenHZ7FVVq1ZROtURwfbtTlG",
    js: "sha384-a1WQdjRj162i159OYq041X6I4K8NenkrI09LlPmiHg0YOb7CR+wJOraXwK9abpnE",
    autoRender: "sha384-bjyGPfbij8/NDKJhSGZNP/khQVgtHUE5exjm4Ydllo42FwIgYsdLO2lXGmRBf5Mz"
  };

  var body = document.querySelector(".note-body");
  if (!body) { return; }

  function loadScript(src, integrity) {
    return new Promise(function (resolve, reject) {
      var s = document.createElement("script");
      s.src = src;
      s.integrity = integrity;
      s.crossOrigin = "anonymous";
      s.onload = resolve;
      s.onerror = reject;
      document.head.appendChild(s);
    });
  }

  function loadStyle(href, integrity) {
    var l = document.createElement("link");
    l.rel = "stylesheet";
    l.href = href;
    l.integrity = integrity;
    l.crossOrigin = "anonymous";
    document.head.appendChild(l);
  }

  function copy(text, button) {
    var done = function () {
      var label = button.textContent;
      button.textContent = "Copied";
      setTimeout(function () { button.textContent = label; }, 1500);
    };
    if (navigator.clipboard && window.isSecureContext) {
      navigator.clipboard.writeText(text).then(done, function () { button.textContent = "Copy failed"; });
    } else {
      var area = document.createElement("textarea");
      area.value = text;
      area.setAttribute("readonly", "");
      area.style.position = "absolute";
      area.style.left = "-9999px";
      document.body.appendChild(area);
      area.select();
      try { document.execCommand("copy"); done(); } catch (e) { button.textContent = "Copy failed"; }
      document.body.removeChild(area);
    }
  }

  /* Citation: the access date is today's date. */
  var today = new Date().toISOString().slice(0, 10);
  document.querySelectorAll("[data-accessed]").forEach(function (el) {
    el.textContent = ". Accessed " + today;
  });
  var actions = document.querySelector(".note-cite__actions");
  if (actions) { actions.hidden = false; }
  document.querySelectorAll("[data-copy-text], [data-copy-target]").forEach(function (button) {
    button.addEventListener("click", function () {
      var target = button.getAttribute("data-copy-target");
      var text = target ? document.getElementById(target).textContent : button.getAttribute("data-copy-text");
      copy(text.replace(/\s+\n/g, "\n").trim(), button);
    });
  });

  /* Copy buttons on code blocks. */
  body.querySelectorAll("div.highlighter-rouge, figure.highlight").forEach(function (block) {
    var code = block.querySelector("pre code") || block.querySelector("pre");
    if (!code) { return; }
    var button = document.createElement("button");
    button.type = "button";
    button.className = "code-copy";
    button.textContent = "Copy";
    button.setAttribute("aria-label", "Copy code");
    button.addEventListener("click", function () { copy(code.innerText, button); });
    block.appendChild(button);
  });

  /* Table of contents: collapsed on narrow screens; marks the current section. */
  var toc = document.querySelector(".note-toc details");
  if (toc && window.matchMedia("(max-width: 1239px)").matches) { toc.open = false; }
  if (toc && "IntersectionObserver" in window) {
    var links = {};
    toc.querySelectorAll("a[href^='#']").forEach(function (a) { links[decodeURIComponent(a.hash.slice(1))] = a; });
    var observer = new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (entry.isIntersecting && links[entry.target.id]) {
          Object.keys(links).forEach(function (k) { links[k].removeAttribute("aria-current"); });
          links[entry.target.id].setAttribute("aria-current", "true");
        }
      });
    }, { rootMargin: "0px 0px -70% 0px" });
    body.querySelectorAll("h2[id], h3[id]").forEach(function (h) { observer.observe(h); });
  }

  /* Maths. */
  if (document.querySelector("[data-notebook-math]")) {
    loadStyle(KATEX + "katex.min.css", KATEX_SRI.css);
    loadScript(KATEX + "katex.min.js", KATEX_SRI.js)
      .then(function () { return loadScript(KATEX + "contrib/auto-render.min.js", KATEX_SRI.autoRender); })
      .then(function () {
        window.renderMathInElement(body, {
          delimiters: [
            { left: "\\[", right: "\\]", display: true },
            { left: "$$", right: "$$", display: true },
            { left: "\\(", right: "\\)", display: false }
          ],
          ignoredClasses: ["highlighter-rouge", "highlight"],
          throwOnError: false
        });
      })
      .catch(function () { /* Maths stays as readable TeX source. */ });
  }

}());

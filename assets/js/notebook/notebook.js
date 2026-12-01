/* The /notes/ page: search, filters and sorting. Without JavaScript the page
   still lists every note, and the filter controls stay hidden. The search
   index (/notes/search.json) is fetched only when someone searches.
   Filters and the search are kept in the URL, e.g. /notes/?q=rag&type=paper-review */
(function () {
  "use strict";

  var form = document.querySelector(".notebook-controls");
  var list = document.getElementById("nb-list");
  if (!form || !list) { return; }

  var items = Array.prototype.slice.call(list.querySelectorAll(".note-item"));
  var status = document.getElementById("nb-status");
  var noResults = document.getElementById("nb-noresults");
  var input = form.querySelector("input[name=q]");
  var selects = {
    type: form.querySelector("select[name=type]"),
    category: form.querySelector("select[name=category]"),
    tag: form.querySelector("select[name=tag]"),
    sort: form.querySelector("select[name=sort]")
  };
  var index = null;
  var loading = null;
  var timer = null;

  /* Lower case, no accents, words separated by single spaces, with a leading
     space so that " term" matches the start of a word. */
  function fold(text) {
    return " " + (text || "").toString().toLowerCase().normalize("NFD")
      .replace(/[\u0300-\u036f]/g, "").replace(/[^a-z0-9\u00c0-\uffff]+/g, " ").trim();
  }

  function value(name) {
    return name === "q" ? input.value.trim() : (selects[name] ? selects[name].value : "");
  }

  function loadIndex() {
    if (!loading) {
      loading = fetch(form.getAttribute("data-search-index"))
        .then(function (r) { return r.json(); })
        .then(function (data) {
          index = {};
          data.notes.forEach(function (n) {
            index[n.url] = {
              title: fold(n.title), summary: fold(n.summary),
              meta: fold([n.type].concat(n.categories, n.tags).join(" ")),
              papers: fold(n.papers.join(" ")), text: fold(n.text)
            };
          });
        })
        .catch(function () { index = {}; });
    }
    return loading;
  }

  /* Score of an item for the search terms; 0 means it does not match. */
  function score(item, terms) {
    if (!terms.length) { return 1; }
    var entry = index && index[item.getAttribute("data-url")];
    var fields = entry || {
      title: fold(item.getAttribute("data-title")), summary: fold(item.textContent),
      meta: fold([item.getAttribute("data-type"), item.getAttribute("data-categories"), item.getAttribute("data-tags")].join(" ")),
      papers: "", text: ""
    };
    var total = 0;
    for (var i = 0; i < terms.length; i += 1) {
      var t = terms[i];
      var s = (fields.title.indexOf(t) > -1 ? 5 : 0) + (fields.papers.indexOf(t) > -1 ? 3 : 0) +
        (fields.meta.indexOf(t) > -1 ? 3 : 0) + (fields.summary.indexOf(t) > -1 ? 2 : 0) +
        (fields.text.indexOf(t) > -1 ? 1 : 0);
      if (!s) { return 0; }
      total += s;
    }
    return total;
  }

  function apply() {
    var q = value("q");
    var terms = fold(q).split(" ").filter(Boolean).map(function (t) { return " " + t; });
    if (terms.length && !index) { loadIndex().then(apply); }
    var type = value("type");
    var category = value("category");
    var tag = value("tag");
    var sort = value("sort") || "newest";
    var shown = [];

    items.forEach(function (item) {
      var ok = (!type || item.getAttribute("data-type") === type) &&
        (!category || item.getAttribute("data-categories").split("|").indexOf(category) > -1) &&
        (!tag || item.getAttribute("data-tags").split("|").indexOf(tag) > -1);
      var s = ok ? score(item, terms) : 0;
      item.hidden = !s;
      item._score = s;
      if (s) { shown.push(item); }
    });

    var by = {
      newest: function (a, b) { return a.getAttribute("data-date") < b.getAttribute("data-date") ? 1 : -1; },
      oldest: function (a, b) { return a.getAttribute("data-date") > b.getAttribute("data-date") ? 1 : -1; },
      updated: function (a, b) { return a.getAttribute("data-updated") < b.getAttribute("data-updated") ? 1 : -1; },
      title: function (a, b) { return a.getAttribute("data-title").localeCompare(b.getAttribute("data-title")); },
      relevance: function (a, b) { return (b._score - a._score) || by.newest(a, b); }
    };
    if (sort === "relevance" && !terms.length) { sort = "newest"; }
    items.slice().sort(by[sort] || by.newest).forEach(function (item) { list.appendChild(item); });

    var active = [];
    if (q) { active.push("“" + q + "”"); }
    ["type", "category", "tag"].forEach(function (k) {
      if (value(k)) { active.push(selects[k].options[selects[k].selectedIndex].text.replace(/\s*\(\d+\)$/, "")); }
    });
    status.textContent = active.length
      ? "Showing " + shown.length + " of " + items.length + " for " + active.join(", ") + "."
      : "";
    noResults.hidden = shown.length > 0;

    var params = new URLSearchParams();
    if (q) { params.set("q", q); }
    ["type", "category", "tag"].forEach(function (k) { if (value(k)) { params.set(k, value(k)); } });
    if (value("sort") && value("sort") !== "newest") { params.set("sort", value("sort")); }
    var query = params.toString();
    history.replaceState(null, "", location.pathname + (query ? "?" + query : "") + location.hash);
  }

  /* Restore state from the URL. */
  var start = new URLSearchParams(location.search);
  input.value = start.get("q") || "";
  Object.keys(selects).forEach(function (k) {
    var v = start.get(k);
    if (v && selects[k] && Array.prototype.some.call(selects[k].options, function (o) { return o.value === v; })) {
      selects[k].value = v;
    }
  });

  form.hidden = false;
  form.addEventListener("submit", function (e) { e.preventDefault(); apply(); });
  input.addEventListener("input", function () {
    clearTimeout(timer);
    timer = setTimeout(apply, 120);
  });
  input.addEventListener("focus", loadIndex, { once: true });
  Object.keys(selects).forEach(function (k) { if (selects[k]) { selects[k].addEventListener("change", apply); } });
  form.addEventListener("reset", function () { setTimeout(apply, 0); });
  document.querySelectorAll("[data-reset]").forEach(function (b) {
    b.addEventListener("click", function () { form.reset(); });
  });
  document.addEventListener("keydown", function (e) {
    var tag = (e.target.tagName || "").toLowerCase();
    if (e.key === "/" && tag !== "input" && tag !== "textarea" && tag !== "select" && !e.target.isContentEditable) {
      e.preventDefault();
      input.focus();
    }
  });
  if (start.toString()) { apply(); }
}());

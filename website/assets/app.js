(function () {
  var page = document.body.dataset.page;
  var select = document.getElementById("lang");
  var codes = Array.from(select.options, function (o) { return o.value; });

  function get(url) {
    return fetch(url).then(function (r) { if (!r.ok) throw new Error(url); return r; });
  }

  function show(lang) {
    select.value = lang;
    return Promise.all([
      get("/content/" + lang + ".json").then(function (r) { return r.json(); }),
      page === "home" ? null : get("/legal/" + page + "." + lang + ".html").then(function (r) { return r.text(); })
    ]).then(function (res) {
      if (select.value !== lang) return;
      var t = res[0];
      document.documentElement.lang = lang;
      if (page !== "home") {
        document.title = t[page] + " - Pocket Water Toys";
        document.getElementById("doc").innerHTML = res[1];
      }
      select.setAttribute("aria-label", t.language);
      document.querySelectorAll("[data-i18n]").forEach(function (el) { el.textContent = t[el.dataset.i18n]; });
      document.querySelectorAll("[data-keep-lang]").forEach(function (a) { a.search = "?language=" + lang; });
    }).catch(function () {
      if (select.value === lang) select.value = document.documentElement.lang;
    });
  }

  select.addEventListener("change", function () {
    history.replaceState(null, "", "?language=" + select.value);
    show(select.value);
  });

  var query = new URLSearchParams(location.search);
  var asked = (query.get("language") || query.get("lang") || query.get("locale") || "").split(/[-_]/)[0].toLowerCase();
  if (asked !== "en" && codes.includes(asked)) show(asked);
  else select.value = "en"; // the browser may restore an older choice on reload
})();

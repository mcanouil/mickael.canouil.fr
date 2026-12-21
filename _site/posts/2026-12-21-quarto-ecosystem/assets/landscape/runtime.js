(function () {
  const scene = document.querySelector(".landscape");
  if (!scene) return;
  const svg = scene.querySelector("svg");
  const field = (name) => scene.querySelector(`.ls-${name}`);
  const card = {
    kind: field("kind"),
    title: field("title"),
    metaphor: field("metaphor"),
    text: field("text"),
    link: field("link"),
  };

  const header = document.getElementById("quarto-header");
  const setNavbar = () => scene.style.setProperty("--ls-navbar", `${header ? header.offsetHeight : 0}px`);
  setNavbar();
  addEventListener("resize", setNavbar);

  if (matchMedia("(prefers-reduced-motion: reduce)").matches) {
    scene.querySelectorAll(".ls-pulse").forEach((dot) => dot.remove());
  }

  scene.querySelectorAll("#ls-hits a").forEach((a) => {
    const vis = a.dataset.vis.split(" ").map((id) => document.getElementById(id));
    const show = () => {
      card.kind.textContent = a.dataset.kind;
      card.title.textContent = a.dataset.name;
      card.metaphor.textContent = a.dataset.metaphor;
      card.text.textContent = a.dataset.text;
      card.link.href = a.getAttribute("href");
      card.link.textContent = a.getAttribute("href").replace(/^https?:\/\//, "").replace(/\/$/, "");
      vis.forEach((v) => v.classList.add("lit"));
    };
    const hide = () => vis.forEach((v) => v.classList.remove("lit"));
    a.addEventListener("mouseenter", show);
    a.addEventListener("focus", show);
    a.addEventListener("mouseleave", hide);
    a.addEventListener("blur", hide);
  });

  const namesButton = scene.querySelector("#ls-names");
  const namesBox = scene.querySelector("#ls-names-box");
  const setNames = (on) => {
    scene.classList.toggle("names", on);
    namesButton.setAttribute("aria-pressed", String(on));
    namesBox.checked = on;
  };
  namesButton.addEventListener("click", () => setNames(!scene.classList.contains("names")));
  namesBox.addEventListener("change", (event) => setNames(event.target.checked));

  const still = scene.querySelector("#ls-still");
  const syncMotion = () => {
    if (scene.classList.contains("still") || scene.classList.contains("away")) svg.pauseAnimations();
    else svg.unpauseAnimations();
  };
  still.addEventListener("click", () => {
    still.setAttribute("aria-pressed", String(scene.classList.toggle("still")));
    syncMotion();
  });
  new IntersectionObserver(([entry]) => {
    scene.classList.toggle("away", !entry.isIntersecting);
    syncMotion();
  }).observe(scene);
})();

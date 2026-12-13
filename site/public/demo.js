// This switch changes only the example on this page.
const toggle = document.querySelector(".toggle");
const title = document.querySelector("#example");
const spoken = title.querySelector(".voice");

toggle.hidden = false;
toggle.addEventListener("click", () => {
  const enabled = toggle.getAttribute("aria-checked") !== "true";
  toggle.setAttribute("aria-checked", String(enabled));
  title.classList.toggle("plain", !enabled);
  spoken.textContent = enabled ? "J’écris en français." : "Jecris en francais.";
});

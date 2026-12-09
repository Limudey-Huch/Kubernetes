// Hangar UI — talks only to /api/ on this same server. nginx forwards it to hangar-api.
const STATUSES = ["ready", "maintenance", "grounded"];

function showError(msg) {
  const el = document.getElementById("error");
  el.textContent = msg;
  el.style.display = msg ? "block" : "none";
}

function render(data) {
  const body = document.getElementById("fleet");
  body.innerHTML = "";
  const counts = { ready: 0, maintenance: 0, grounded: 0 };
  for (const a of data.aircraft) {
    counts[a.status] = (counts[a.status] || 0) + 1;
    const tr = document.createElement("tr");
    const buttons = STATUSES.filter((s) => s !== a.status)
      .map((s) => `<button data-id="${a.id}" data-status="${s}">${s}</button>`).join("");
    tr.innerHTML = `<td><b>${a.tail}</b></td><td>${a.model}</td>` +
      `<td class="status ${a.status}">${a.status}</td><td>${buttons}</td>`;
    body.appendChild(tr);
  }
  for (const s of STATUSES) document.getElementById("n-" + s).textContent = counts[s];
  document.getElementById("served-by").textContent = data.served_by;
}

async function load() {
  try {
    const res = await fetch("api/aircraft", { cache: "no-store" });
    const data = await res.json().catch(() => ({}));
    if (!res.ok) throw new Error(data.error || `HTTP ${res.status}`);
    render(data);
    showError("");
  } catch (e) {
    showError("Cannot reach the fleet API: " + e.message);
  }
}

document.addEventListener("click", async (ev) => {
  const b = ev.target.closest("button[data-id]");
  if (!b) return;
  try {
    const res = await fetch(`api/aircraft/${b.dataset.id}/status`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ status: b.dataset.status }),
    });
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
  } catch (e) {
    showError("Update failed: " + e.message);
  }
  load();
});

load();
setInterval(load, 3000);

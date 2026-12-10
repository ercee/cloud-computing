const cfg = window.APP_CONFIG;
const scope = `api://${cfg.clientId}/access_as_user`;

const ga = document.createElement("script");
ga.async = true;
ga.src = `https://www.googletagmanager.com/gtag/js?id=${cfg.gaMeasurementId}`;
document.head.append(ga);
window.dataLayer = window.dataLayer || [];
function gtag() { dataLayer.push(arguments); }
gtag("js", new Date());
gtag("config", cfg.gaMeasurementId);

const auth = new msal.PublicClientApplication({
  auth: {
    clientId: cfg.clientId,
    authority: `https://login.microsoftonline.com/${cfg.tenantId}`,
    redirectUri: location.origin + "/",
  },
  cache: { cacheLocation: "sessionStorage" },
});

const $ = (id) => document.getElementById(id);

async function token() {
  const account = auth.getActiveAccount();
  const res = await auth.acquireTokenSilent({ scopes: [scope], account })
    .catch(() => auth.acquireTokenRedirect({ scopes: [scope] }));
  return res.accessToken;
}

async function api(path, options = {}) {
  const res = await fetch(cfg.apiBase + path, {
    ...options,
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${await token()}`,
    },
  });
  if (!res.ok) throw new Error(`${res.status} ${await res.text()}`);
  return res.status === 204 ? null : res.json();
}

async function loadTasks() {
  const tasks = await api("/tasks");
  $("tasks").replaceChildren(...tasks.map((t) => {
    const li = document.createElement("li");
    li.textContent = t.title + " ";
    const del = document.createElement("button");
    del.textContent = "Delete";
    del.onclick = async () => {
      await api(`/tasks/${t.id}`, { method: "DELETE" });
      loadTasks();
    };
    li.append(del);
    return li;
  }));
}

async function loadFiles() {
  const files = await api("/files");
  $("files").replaceChildren(...files.map((f) => {
    const li = document.createElement("li");
    const a = document.createElement("a");
    a.href = f.download_url;
    a.textContent = f.key.split("/").pop();
    li.append(a, ` (${f.size} bytes)`);
    return li;
  }));
}

$("task-form").onsubmit = async (e) => {
  e.preventDefault();
  await api("/tasks", {
    method: "POST",
    body: JSON.stringify({ title: $("task-title").value }),
  });
  gtag("event", "add_task");
  $("task-title").value = "";
  loadTasks();
};

$("file").onchange = async (e) => {
  const file = e.target.files[0];
  if (!file) return;
  $("upload-status").textContent = "Uploading...";
  const { url } = await api("/upload-url", {
    method: "POST",
    body: JSON.stringify({ filename: file.name, contentType: file.type }),
  });
  const put = await fetch(url, {
    method: "PUT", body: file, headers: { "Content-Type": file.type },
  });
  if (!put.ok) { $("upload-status").textContent = "Upload failed"; return; }
  gtag("event", "upload_note", { file_type: file.type });
  $("upload-status").textContent = "Uploaded. Processing...";
  // The S3 event Lambda writes the metadata shortly after.
  setTimeout(() => { loadFiles(); $("upload-status").textContent = ""; }, 3000);
};

function render() {
  const account = auth.getActiveAccount();
  $("app").hidden = !account;
  $("who").textContent = account ? account.username : "";
  $("auth").textContent = account ? "Sign out" : "Sign in";
  if (account) { loadTasks(); loadFiles(); }
}

$("auth").onclick = () => {
  if (auth.getActiveAccount()) auth.logoutRedirect();
  else auth.loginRedirect({ scopes: [scope] });
};

auth.initialize().then(() => auth.handleRedirectPromise()).then((res) => {
  if (res) {
    auth.setActiveAccount(res.account);
    gtag("event", "login", { method: "entra" });
  } else if (auth.getAllAccounts().length) {
    auth.setActiveAccount(auth.getAllAccounts()[0]);
  }
  render();
});

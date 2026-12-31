document.addEventListener("DOMContentLoaded", () => {
  const uploader = document.getElementById("s3_uploader");
  if (!uploader) return;

  const fileInput = uploader.querySelector("input[type='file']");
  const s3Url = uploader.dataset.url;
  const fields = JSON.parse(uploader.dataset.fields);
  const callbackUrl = uploader.dataset.callbackUrl;
  const mimeByExt = {
    jpg: "image/jpeg",
    jpeg: "image/jpeg",
    png: "image/png",
    gif: "image/gif",
    tif: "image/tiff",
    tiff: "image/tiff",
  };

  fileInput.addEventListener("change", async () => {
    const file = fileInput.files[0];
    if (!file) return;

    document.body.classList.add("uploading");
    document.body.classList.remove("error");

    try {
      const ext = file.name.split(".").pop().toLowerCase();
      const contentType = file.type || mimeByExt[ext] || "application/octet-stream";

      const formData = new FormData();
      for (const [k, v] of Object.entries(fields)) {
        formData.append(k, v);
      }
      formData.append("Content-Type", contentType);
      formData.append("file", file);

      const s3Res = await fetch(s3Url, { method: "POST", body: formData });
      if (!s3Res.ok) throw new Error(`S3 upload failed: ${s3Res.status}`);

      const xml = new DOMParser().parseFromString(await s3Res.text(), "application/xml");
      const location = xml.querySelector("Location")?.textContent;
      if (!location) throw new Error("S3 response missing Location");

      const csrfMeta = document.querySelector("meta[name='csrf-token']");
      const headers = { "Content-Type": "application/json", "Accept": "application/json" };
      if (csrfMeta) headers["X-CSRF-Token"] = csrfMeta.content;

      const createRes = await fetch(callbackUrl, {
        method: "POST",
        headers,
        body: JSON.stringify({
          snapshot: { s3_scene_url: location },
          filepath: new URL(location).pathname,
          filetype: contentType,
          filesize: file.size,
        }),
      });
      if (!createRes.ok) throw new Error(`Snapshot create failed: ${createRes.status}`);

      const { url } = await createRes.json();
      window.location.href = url;
    } catch (err) {
      console.error(err);
      document.body.classList.add("error");
      document.body.classList.remove("uploading");
      fileInput.value = "";
    }
  });
});

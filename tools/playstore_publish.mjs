#!/usr/bin/env node
/**
 * Google Play Developer API v3 publisher (zero external dependencies, Node 18+).
 *
 * Modes:
 *   node tools/playstore_publish.mjs --max-code
 *     Prints the highest existing bundle versionCode in Play Console (or 0).
 *
 *   node tools/playstore_publish.mjs
 *     Uploads signed AAB once and assigns it to one or more Play tracks
 *     (e.g. "alpha,beta,production") in a single atomic Edit, with bilingual
 *     release notes and automatic draft / changesNotSentForReview fallback.
 */

import fs from "node:fs";
import path from "node:path";
import crypto from "node:crypto";

const PLAY_SCOPE = "https://www.googleapis.com/auth/androidpublisher";
const TOKEN_URL = "https://oauth2.googleapis.com/token";
const API_ROOT = "https://androidpublisher.googleapis.com/androidpublisher/v3/applications";
const UPLOAD_ROOT = "https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications";
const VALID_TRACKS = new Set(["internal", "alpha", "beta", "production"]);
const VALID_STATUSES = new Set(["completed", "draft", "inProgress", "halted"]);

function loadServiceAccount() {
  const raw = (process.env.PLAY_STORE_SERVICE_ACCOUNT_JSON || "").trim();
  if (!raw) {
    throw new Error("PLAY_STORE_SERVICE_ACCOUNT_JSON environment variable is empty.");
  }
  const parsed = JSON.parse(raw);
  if (!parsed.client_email || !parsed.private_key) {
    throw new Error("Service account JSON is missing client_email or private_key.");
  }
  return parsed;
}

async function getAccessToken(sa) {
  const now = Math.floor(Date.now() / 1000);
  const b64u = (obj) => Buffer.from(JSON.stringify(obj)).toString("base64url");
  const header = b64u({ alg: "RS256", typ: "JWT" });
  const claim = b64u({
    iss: sa.client_email,
    scope: PLAY_SCOPE,
    aud: TOKEN_URL,
    iat: now,
    exp: now + 3600,
  });
  const unsigned = `${header}.${claim}`;
  const sig = crypto.createSign("RSA-SHA256").update(unsigned).sign(sa.private_key, "base64url");

  const res = await fetch(TOKEN_URL, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${unsigned}.${sig}`,
    }),
    signal: AbortSignal.timeout(25_000),
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok || !data.access_token) {
    throw new Error(
      `Google OAuth2 token failed (${res.status}): ${data.error_description || data.error || JSON.stringify(data)}`
    );
  }
  return data.access_token;
}

async function playFetch(token, url, { method = "GET", body, rawBody, contentType, timeoutMs = 60_000 } = {}) {
  const headers = { Authorization: `Bearer ${token}` };
  let payload;
  if (rawBody !== undefined) {
    headers["Content-Type"] = contentType || "application/octet-stream";
    payload = rawBody;
  } else if (body !== undefined) {
    headers["Content-Type"] = "application/json";
    payload = JSON.stringify(body);
  }

  const res = await fetch(url, {
    method,
    headers,
    body: payload,
    signal: AbortSignal.timeout(timeoutMs),
  });
  const text = await res.text();
  let json = null;
  try {
    json = text ? JSON.parse(text) : {};
  } catch {
    json = { raw: text };
  }
  if (!res.ok) {
    const msg = json?.error?.message || text || `HTTP ${res.status}`;
    const err = new Error(`Google Play API (${res.status}): ${msg}`);
    err.status = res.status;
    err.apiError = json?.error;
    throw err;
  }
  return json;
}

function writeGithubOutput(kv) {
  const outFile = process.env.GITHUB_OUTPUT;
  if (!outFile) return;
  const lines = Object.entries(kv).map(([k, v]) => `${k}=${String(v).replace(/\r?\n/g, " ")}`);
  fs.appendFileSync(outFile, `${lines.join("\n")}\n`, "utf8");
}

function parseTracks(raw) {
  const list = String(raw || "")
    .split(",")
    .map((s) => s.trim().toLowerCase())
    .filter(Boolean);
  const unique = [...new Set(list)];
  if (!unique.length) {
    throw new Error("TRACKS is empty. Provide at least one of: internal, alpha, beta, production.");
  }
  for (const t of unique) {
    if (!VALID_TRACKS.has(t)) {
      throw new Error(`Invalid Play track '${t}'. Allowed: internal, alpha, beta, production.`);
    }
  }
  return unique;
}

function buildReleaseNotes() {
  const idText = (process.env.RELEASE_NOTES_ID || "").trim();
  const enText = (process.env.RELEASE_NOTES_EN || "").trim();
  const notes = [];
  if (idText) notes.push({ language: "id", text: idText.slice(0, 500) });
  if (enText) notes.push({ language: "en-US", text: enText.slice(0, 500) });
  return notes;
}

function isDraftAppError(err) {
  return err?.status === 400 && /draft\s+app|status\s+draft/i.test(err?.message || "");
}

function isChangesNotSentError(err) {
  return err?.status === 400 && /changesNotSentForReview/i.test(err?.message || "");
}

async function queryMaxVersionCode(token, packageName) {
  const pkgEnc = encodeURIComponent(packageName);
  const base = `${API_ROOT}/${pkgEnc}/edits`;
  const edit = await playFetch(token, base, { method: "POST", body: {} });
  const editId = edit.id;
  try {
    const bundlesRes = await playFetch(token, `${base}/${encodeURIComponent(editId)}/bundles`);
    const bundles = bundlesRes.bundles || [];
    let maxCode = 0;
    for (const b of bundles) {
      const c = Number(b.versionCode) || 0;
      if (c > maxCode) maxCode = c;
    }
    console.log(String(maxCode));
  } finally {
    await playFetch(token, `${base}/${encodeURIComponent(editId)}`, { method: "DELETE" }).catch(() => {});
  }
}

async function publishRelease(token, packageName) {
  const aabPath = (process.env.AAB_PATH || "").trim();
  if (!aabPath || !fs.existsSync(aabPath)) {
    throw new Error(`AAB file not found: '${aabPath}'`);
  }
  const tracks = parseTracks(process.env.TRACKS || "alpha");
  const requestedStatus = (process.env.PLAY_STATUS || "draft").trim();
  if (!VALID_STATUSES.has(requestedStatus)) {
    throw new Error(`Invalid PLAY_STATUS '${requestedStatus}'.`);
  }
  const autoDraftFallback = (process.env.AUTO_DRAFT_FALLBACK || "true").toLowerCase() !== "false";
  const cnsfrMode = (process.env.CHANGES_NOT_SENT_FOR_REVIEW || "auto").toLowerCase();
  const userFractionRaw = (process.env.USER_FRACTION || "").trim();
  const userFraction = userFractionRaw ? Number(userFractionRaw) : null;
  if (requestedStatus === "inProgress" && (userFraction === null || Number.isNaN(userFraction) || userFraction <= 0 || userFraction >= 1)) {
    throw new Error("USER_FRACTION must be between 0.01 and 0.99 when PLAY_STATUS=inProgress.");
  }

  const releaseName = (process.env.RELEASE_NAME || "").trim();
  const releaseNotes = buildReleaseNotes();
  const aabBuf = fs.readFileSync(aabPath);
  const sizeMb = (aabBuf.length / 1048576).toFixed(2);

  console.log(`Package      : ${packageName}`);
  console.log(`AAB          : ${path.basename(aabPath)} (${sizeMb} MB)`);
  console.log(`Target tracks: ${tracks.join(", ")}`);
  console.log(`Status req   : ${requestedStatus} (autoDraftFallback=${autoDraftFallback})`);

  const pkgEnc = encodeURIComponent(packageName);
  const base = `${API_ROOT}/${pkgEnc}/edits`;
  const uploadBase = `${UPLOAD_ROOT}/${pkgEnc}/edits`;

  const edit = await playFetch(token, base, { method: "POST", body: {} });
  const editId = edit.id;
  const editUrl = `${base}/${encodeURIComponent(editId)}`;
  const uploadUrl = `${uploadBase}/${encodeURIComponent(editId)}`;
  let committed = false;

  const makeReleaseObj = (versionCode, status) => {
    const obj = {
      versionCodes: [String(versionCode)],
      status,
    };
    if (releaseName) obj.name = releaseName;
    if (releaseNotes.length) obj.releaseNotes = releaseNotes;
    if (status === "inProgress" && userFraction) obj.userFraction = userFraction;
    return obj;
  };

  const assignAllTracks = async (versionCode, status) => {
    for (const track of tracks) {
      console.log(`Assigning versionCode ${versionCode} -> track '${track}' (status='${status}')...`);
      await playFetch(token, `${editUrl}/tracks/${encodeURIComponent(track)}`, {
        method: "PUT",
        body: {
          track,
          releases: [makeReleaseObj(versionCode, status)],
        },
      });
    }
  };

  const commitEdit = async (forceChangesNotSent) => {
    const qs = forceChangesNotSent ? "?changesNotSentForReview=true" : "";
    console.log(`Committing Edit ${editId}${qs}...`);
    await playFetch(token, `${editUrl}:commit${qs}`, {
      method: "POST",
      timeoutMs: 90_000,
    });
  };

  try {
    console.log(`Created Edit ${editId}. Uploading AAB bundle...`);
    const uploadRes = await playFetch(token, `${uploadUrl}/bundles?uploadType=media`, {
      method: "POST",
      rawBody: aabBuf,
      contentType: "application/octet-stream",
      timeoutMs: 300_000,
    });
    const versionCode = Number(uploadRes.versionCode);
    console.log(`Uploaded AAB successfully! versionCode=${versionCode}, sha256=${uploadRes.sha256 || "n/a"}`);

    let effectiveStatus = requestedStatus;
    try {
      await assignAllTracks(versionCode, effectiveStatus);
    } catch (err) {
      if (autoDraftFallback && effectiveStatus !== "draft" && isDraftAppError(err)) {
        console.warn(`::warning::${err.message} -> Falling back to status='draft'.`);
        effectiveStatus = "draft";
        await assignAllTracks(versionCode, effectiveStatus);
      } else {
        throw err;
      }
    }

    let usedCnsfr = cnsfrMode === "true";
    try {
      await commitEdit(usedCnsfr);
    } catch (err) {
      if (autoDraftFallback && effectiveStatus !== "draft" && isDraftAppError(err)) {
        console.warn(`::warning::${err.message} -> Re-assigning tracks with status='draft' and retrying commit.`);
        effectiveStatus = "draft";
        await assignAllTracks(versionCode, effectiveStatus);
        try {
          await commitEdit(usedCnsfr);
        } catch (err2) {
          if (cnsfrMode === "auto" && !usedCnsfr && isChangesNotSentError(err2)) {
            console.warn(`::warning::${err2.message} -> Retrying commit with changesNotSentForReview=true.`);
            usedCnsfr = true;
            await commitEdit(true);
          } else {
            throw err2;
          }
        }
      } else if (cnsfrMode === "auto" && !usedCnsfr && isChangesNotSentError(err)) {
        console.warn(`::warning::${err.message} -> Retrying commit with changesNotSentForReview=true.`);
        usedCnsfr = true;
        await commitEdit(true);
      } else {
        throw err;
      }
    }

    committed = true;
    console.log(
      `SUCCESS! Published versionCode ${versionCode} to [${tracks.join(", ")}] with status='${effectiveStatus}' (editId=${editId}, changesNotSentForReview=${usedCnsfr}).`
    );

    writeGithubOutput({
      uploaded_version_code: versionCode,
      published_tracks: tracks.join(","),
      effective_status: effectiveStatus,
      edit_id: editId,
      changes_not_sent_for_review: usedCnsfr,
    });
  } finally {
    if (!committed) {
      await playFetch(token, editUrl, { method: "DELETE" }).catch(() => {});
    }
  }
}

async function main() {
  const packageName = (process.env.PACKAGE_NAME || "id.nufat.gasingnusantara").trim();
  const sa = loadServiceAccount();
  const token = await getAccessToken(sa);

  if (process.argv.includes("--max-code")) {
    await queryMaxVersionCode(token, packageName);
    return;
  }
  await publishRelease(token, packageName);
}

main().catch((err) => {
  console.error(`::error::${err.message || err}`);
  process.exit(1);
});

// Dish and kitchen photos.
//
// Production keeps photos on Cloudinary (free plan, no card; Firebase Storage needs the paid
// Blaze plan). The app asks photoUploadTicket for a signed, single-photo upload ticket that only
// allows `photos/<uid>/<random id>`, so nobody can write into another cook's folder. The dish
// stores the path `<uid>/<id>`, the same shape the emulator's Storage paths have.
// Local emulators keep using Storage (no Cloudinary account needed).

import { createHash, randomUUID } from "node:crypto";
import { onCall } from "firebase-functions/v2/https";
import { getStorage } from "firebase-admin/storage";
import { fail, requireAuth } from "./common.js";

/** CLOUDINARY_URL = cloudinary://<api_key>:<api_secret>@<cloud_name> (Cloudinary dashboard). */
export function cloudinary() {
  const m = /^cloudinary:\/\/([^:]+):([^@]+)@(.+)$/.exec(process.env.CLOUDINARY_URL ?? "");
  return m ? { apiKey: m[1], apiSecret: m[2], cloudName: m[3] } : null;
}

/** Cloudinary's request signature: sorted `k=v` pairs joined by &, then the secret, SHA-1. */
export function signParams(params: Record<string, string | number>, secret: string): string {
  const str = Object.keys(params).sort().map((k) => `${k}=${params[k]}`).join("&");
  return createHash("sha1").update(str + secret).digest("hex");
}

export const photoUploadTicket = onCall(async (req) => {
  const uid = requireAuth(req);
  const c = cloudinary();
  if (!c) fail("PHOTOS_OFF");
  const id = randomUUID();
  const params = {
    allowed_formats: "jpg,png,webp",
    public_id: `photos/${uid}/${id}`,
    timestamp: Math.floor(Date.now() / 1000),
    // Stored at most 1600 px: keeps the free plan's storage small.
    transformation: "c_limit,w_1600,h_1600",
  };
  return {
    upload_url: `https://api.cloudinary.com/v1_1/${c.cloudName}/image/upload`,
    fields: { ...params, api_key: c.apiKey, signature: signParams(params, c.apiSecret) },
    path: `${uid}/${id}`,
  };
});

/** Deletes every photo under photos/<uid>/ (account deletion). */
export async function deletePhotos(uid: string): Promise<void> {
  const c = cloudinary();
  if (!c) {
    await getStorage().bucket().deleteFiles({ prefix: `photos/${uid}/` });
    return;
  }
  const url = `https://api.cloudinary.com/v1_1/${c.cloudName}/resources/image/upload?prefix=${encodeURIComponent(`photos/${uid}/`)}`;
  const res = await fetch(url, {
    method: "DELETE",
    headers: { Authorization: `Basic ${Buffer.from(`${c.apiKey}:${c.apiSecret}`).toString("base64")}` },
  });
  if (!res.ok) throw new Error(`cloudinary delete ${res.status}`);
}

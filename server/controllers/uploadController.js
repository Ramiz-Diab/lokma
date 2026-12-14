// Photo upload for kitchens and dishes. Files are saved under uploads/<kitchenId>/ and
// served at /uploads/... Only a kitchen's owner can upload into it.
import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import multer from "multer";
import { fail } from "../middleware/errors.js";
import { requireMyKitchen } from "../services/access.js";

export const UPLOAD_DIR = path.resolve(process.env.UPLOAD_DIR ?? "uploads");
const TYPES = { "image/jpeg": "jpg", "image/png": "png", "image/webp": "webp" };

const storage = multer.diskStorage({
  destination(req, file, cb) {
    const dir = path.join(UPLOAD_DIR, String(req.kitchen._id));
    fs.mkdirSync(dir, { recursive: true });
    cb(null, dir);
  },
  filename(req, file, cb) {
    cb(null, `${crypto.randomUUID()}.${TYPES[file.mimetype]}`);
  },
});

export const photoUpload = multer({
  storage,
  limits: { fileSize: 5 * 1024 * 1024, files: 1 },
  fileFilter(req, file, cb) {
    cb(null, Boolean(TYPES[file.mimetype]));
  },
}).single("photo");

export const loadKitchen = async (req, res, next) => {
  req.kitchen = await requireMyKitchen(req.user);
  next();
};

// POST /uploads (multipart, field "photo") → { path }
export const uploadPhoto = (req, res) => {
  if (!req.file) fail("LOKMA_BAD_INPUT", 400, { photo: "a jpeg, png or webp up to 5 MB" });
  res.status(201).json({ path: `/uploads/${req.kitchen._id}/${req.file.filename}` });
};

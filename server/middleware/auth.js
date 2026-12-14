// Sign-in tokens (JWT). The app sends "Authorization: Bearer <token>".
import jwt from "jsonwebtoken";
import mongoose from "mongoose";
import User from "../models/userModel.js";
import { fail } from "./errors.js";

export function issueToken(user) {
  return jwt.sign({ sub: String(user._id) }, process.env.JWT_SECRET, {
    expiresIn: process.env.JWT_EXPIRES_IN ?? "30d",
  });
}

async function userFromRequest(req) {
  const header = req.get("authorization") ?? "";
  const m = header.match(/^Bearer\s+(.+)$/i);
  if (!m) return null;
  let payload;
  try {
    payload = jwt.verify(m[1], process.env.JWT_SECRET);
  } catch {
    fail("LOKMA_AUTH_REQUIRED", 401);
  }
  if (!mongoose.isValidObjectId(payload.sub)) fail("LOKMA_AUTH_REQUIRED", 401);
  // A deleted account's token stops working at once.
  const user = await User.findById(payload.sub);
  if (!user) fail("LOKMA_AUTH_REQUIRED", 401);
  return user;
}

/** Signed-in users only. Sets req.user. */
export async function requireAuth(req, res, next) {
  req.user = await userFromRequest(req);
  if (!req.user) fail("LOKMA_AUTH_REQUIRED", 401);
  next();
}

/** Guests welcome; req.user is set when a valid token is sent. */
export async function optionalAuth(req, res, next) {
  req.user = await userFromRequest(req);
  next();
}

/** Admins only (use after requireAuth). */
export function requireAdmin(req, res, next) {
  if (!req.user?.isAdmin) fail("LOKMA_FORBIDDEN", 403);
  next();
}

// One error shape for the whole API: { error: "LOKMA_CODE", details? }.
// The codes are the same ones the app already understands from the Supabase backend.
import mongoose from "mongoose";

export class LokmaError extends Error {
  constructor(code, status = 400, details = undefined) {
    super(code);
    this.code = code;
    this.status = status;
    this.details = details;
  }
}

export const fail = (code, status = 400, details) => {
  throw new LokmaError(code, status, details);
};

export function notFound(req, res) {
  res.status(404).json({ error: "LOKMA_NOT_FOUND" });
}

// eslint-disable-next-line no-unused-vars
export function errorHandler(err, req, res, next) {
  if (err instanceof LokmaError) {
    return res.status(err.status).json({ error: err.code, ...(err.details !== undefined && { details: err.details }) });
  }
  if (err instanceof mongoose.Error.ValidationError) {
    const details = Object.fromEntries(Object.entries(err.errors).map(([k, v]) => [k, v.message]));
    return res.status(400).json({ error: "LOKMA_BAD_INPUT", details });
  }
  if (err instanceof mongoose.Error.CastError) {
    return res.status(400).json({ error: "LOKMA_BAD_INPUT", details: { [err.path]: "invalid value" } });
  }
  if (err?.type === "entity.parse.failed") {
    return res.status(400).json({ error: "LOKMA_BAD_INPUT" });
  }
  console.error(err);
  res.status(500).json({ error: "LOKMA_INTERNAL" });
}

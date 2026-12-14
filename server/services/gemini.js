// Minimal Gemini REST client. Returns null on ANY problem (no key, timeout, HTTP error,
// malformed JSON) so callers always fall back to the deterministic rules.
const ENDPOINT = "https://generativelanguage.googleapis.com/v1beta/models";

async function call(system, user, generationConfig, timeoutMs) {
  const key = process.env.GEMINI_API_KEY;
  if (!key) return null;
  const model = process.env.GEMINI_MODEL || "gemini-2.5-flash";
  try {
    const res = await fetch(`${ENDPOINT}/${model}:generateContent`, {
      method: "POST",
      signal: AbortSignal.timeout(timeoutMs),
      headers: { "Content-Type": "application/json", "x-goog-api-key": key },
      body: JSON.stringify({
        systemInstruction: { parts: [{ text: system }] },
        contents: [{ role: "user", parts: [{ text: user }] }],
        generationConfig,
      }),
    });
    if (!res.ok) {
      console.error("gemini http", res.status, (await res.text()).slice(0, 300));
      return null;
    }
    const data = await res.json();
    const text = data?.candidates?.[0]?.content?.parts?.map((p) => p.text ?? "").join("");
    return typeof text === "string" && text.trim() ? text : null;
  } catch (e) {
    console.error("gemini error", String(e));
    return null;
  }
}

export async function geminiJson(system, user, schema, { timeoutMs = 8000, temperature = 0.2 } = {}) {
  const text = await call(system, user, { temperature, responseMimeType: "application/json", responseSchema: schema }, timeoutMs);
  if (!text) return null;
  try {
    return JSON.parse(text);
  } catch {
    return null;
  }
}

export async function geminiText(system, user, { timeoutMs = 8000, temperature = 0.4, maxOutputTokens = 400 } = {}) {
  const text = await call(system, user, { temperature, maxOutputTokens }, timeoutMs);
  return text ? text.trim() : null;
}

// Minimal Gemini REST client. Returns null on ANY problem (no key, timeout, HTTP error,
// malformed JSON) so callers always fall back to the deterministic rules.

const ENDPOINT = "https://generativelanguage.googleapis.com/v1beta/models";

export function geminiConfigured(): boolean {
  return !!process.env.GEMINI_API_KEY;
}

async function call(
  system: string,
  user: string,
  generationConfig: Record<string, unknown>,
  timeoutMs: number,
): Promise<string | null> {
  const key = process.env.GEMINI_API_KEY;
  if (!key) return null;
  const model = process.env.GEMINI_MODEL ?? "gemini-3.5-flash-lite";
  const ctrl = new AbortController();
  const timer = setTimeout(() => ctrl.abort(), timeoutMs);
  const started = Date.now();
  const send = () => fetch(`${ENDPOINT}/${model}:generateContent`, {
    method: "POST",
    signal: ctrl.signal,
    headers: { "Content-Type": "application/json", "x-goog-api-key": key },
    body: JSON.stringify({
      systemInstruction: { parts: [{ text: system }] },
      contents: [{ role: "user", parts: [{ text: user }] }],
      generationConfig,
    }),
  });
  try {
    let res = await send();
    // "Busy" answers (503 high demand, 429 rate limit) often pass in a moment: one retry,
    // only while there is still time left before the caller's timeout.
    if ((res.status === 503 || res.status === 429) && Date.now() - started < timeoutMs / 2) {
      await new Promise((r) => setTimeout(r, 700));
      res = await send();
    }
    if (!res.ok) {
      console.error("gemini http", res.status, (await res.text()).slice(0, 300));
      return null;
    }
    const data = await res.json();
    const text = data?.candidates?.[0]?.content?.parts?.map((p: { text?: string }) => p.text ?? "").join("");
    return typeof text === "string" && text.trim() ? text : null;
  } catch (e) {
    console.error("gemini error", String(e));
    return null;
  } finally {
    clearTimeout(timer);
  }
}

export async function geminiJson<T>(
  system: string,
  user: string,
  schema: Record<string, unknown>,
  { timeoutMs = 8000, temperature = 0.2 } = {},
): Promise<T | null> {
  const text = await call(system, user, {
    temperature,
    responseMimeType: "application/json",
    responseSchema: schema,
  }, timeoutMs);
  if (!text) return null;
  try {
    return JSON.parse(text) as T;
  } catch {
    return null;
  }
}

export async function geminiText(
  system: string,
  user: string,
  { timeoutMs = 8000, temperature = 0.4, maxOutputTokens = 400 } = {},
): Promise<string | null> {
  const text = await call(system, user, { temperature, maxOutputTokens }, timeoutMs);
  return text ? text.trim() : null;
}

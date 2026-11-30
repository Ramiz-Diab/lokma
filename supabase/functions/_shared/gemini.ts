// Minimal Gemini REST client. Returns null on ANY problem (no key, timeout, HTTP error,
// malformed JSON) so callers always fall back to the deterministic rules.

const ENDPOINT = "https://generativelanguage.googleapis.com/v1beta/models";

export function geminiConfigured(): boolean {
  return !!Deno.env.get("GEMINI_API_KEY");
}

async function call(
  system: string,
  user: string,
  generationConfig: Record<string, unknown>,
  timeoutMs: number,
): Promise<string | null> {
  const key = Deno.env.get("GEMINI_API_KEY");
  if (!key) return null;
  const model = Deno.env.get("GEMINI_MODEL") ?? "gemini-2.5-flash";
  const ctrl = new AbortController();
  const timer = setTimeout(() => ctrl.abort(), timeoutMs);
  try {
    const res = await fetch(`${ENDPOINT}/${model}:generateContent`, {
      method: "POST",
      signal: ctrl.signal,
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

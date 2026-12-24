// RIDEON · trip-assistant — DRAFT edge function (Supabase / Deno).
//
// STATUS: not deployed, not tested against a live LLM provider. No secrets or
// provider URLs live in the repository. Configure on the server side only:
//
//   supabase secrets set TRIP_ASSISTANT_API_URL=https://<provider>/v1/chat/completions
//   supabase secrets set TRIP_ASSISTANT_API_KEY=<key>
//   supabase secrets set TRIP_ASSISTANT_MODEL=<model-name>
//
// The mobile app currently uses the offline trip planner in
// lib/core/services/trip_planner.dart. This function is the Phase 3 server
// upgrade described in ROADMAP.md.
//
// Design rules:
//   * The client sends only a trip planning request (no precise home location).
//   * The function never invents emergency/rescue dispatches.
//   * If no provider is configured it answers 503 so the app falls back to the
//     offline planner instead of faking an AI response.
//   * Output is plain text advice validated against the allowed keys.

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: corsHeaders() });
  }
  if (req.method !== "POST") {
    return json({ error: "METHOD_NOT_ALLOWED" }, 405);
  }

  // verify_jwt = true in supabase/config.toml; Supabase enforces the JWT before
  // the function runs. We double-check the Authorization header is present.
  if (!req.headers.get("Authorization")) {
    return json({ error: "AUTH_REQUIRED" }, 401);
  }

  let payload: TripRequest;
  try {
    payload = await req.json();
  } catch {
    return json({ error: "INVALID_JSON" }, 400);
  }

  const validation = validate(payload);
  if (validation !== null) {
    return json({ error: "INVALID_REQUEST", detail: validation }, 400);
  }

  const apiUrl = Deno.env.get("TRIP_ASSISTANT_API_URL");
  const apiKey = Deno.env.get("TRIP_ASSISTANT_API_KEY");
  const model = Deno.env.get("TRIP_ASSISTANT_MODEL") ?? "default";
  if (!apiUrl || !apiKey) {
    // Honest failure: the app falls back to the offline planner.
    return json({ error: "ASSISTANT_NOT_CONFIGURED" }, 503);
  }

  const systemPrompt = [
    "You are RIDEON's motorcycle trip planning assistant.",
    "Answer in Russian unless the request language is English.",
    "Give concise, practical routes with safety notes.",
    "Never reward or encourage speeding.",
    "You are not an emergency service: for danger tell the rider to contact local emergency services.",
    "Do not invent exact coordinates; describe places by name.",
  ].join(" ");

  const userPrompt = [
    `Start: ${payload.start}`,
    `Duration hours: ${payload.hours}`,
    `Riding style: ${payload.style}`,
    `Experience: ${payload.experience}`,
    `Wishes: ${payload.wishes ?? "—"}`,
  ].join("\n");

  try {
    const upstream = await fetch(apiUrl, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${apiKey}`,
      },
      body: JSON.stringify({
        model,
        messages: [
          { role: "system", content: systemPrompt },
          { role: "user", content: userPrompt },
        ],
        max_tokens: 700,
        temperature: 0.6,
      }),
    });

    if (!upstream.ok) {
      // Never leak provider bodies or keys to the client.
      return json({ error: "ASSISTANT_UPSTREAM_ERROR" }, 502);
    }

    const data = await upstream.json();
    const text: string =
      data?.choices?.[0]?.message?.content?.toString().trim() ?? "";
    if (text.length === 0) {
      return json({ error: "ASSISTANT_EMPTY_RESPONSE" }, 502);
    }
    return json({ text, source: "server" }, 200);
  } catch {
    return json({ error: "ASSISTANT_UPSTREAM_UNREACHABLE" }, 502);
  }
});

interface TripRequest {
  start: string;
  hours: number;
  style: "calm" | "scenic" | "twisties" | "mixed";
  experience: "newbie" | "confident" | "experienced";
  wishes?: string;
}

function validate(p: TripRequest | null): string | null {
  if (!p || typeof p !== "object") return "body";
  if (typeof p.start !== "string" || p.start.trim().length < 2) return "start";
  if (typeof p.hours !== "number" || p.hours < 0.5 || p.hours > 12) {
    return "hours";
  }
  const styles = ["calm", "scenic", "twisties", "mixed"];
  if (!styles.includes(p.style)) return "style";
  const levels = ["newbie", "confident", "experienced"];
  if (!levels.includes(p.experience)) return "experience";
  if (p.wishes !== undefined && typeof p.wishes !== "string") return "wishes";
  if ((p.wishes ?? "").length > 500) return "wishes";
  // Do not accept coordinates from the client at all.
  return null;
}

function corsHeaders(): HeadersInit {
  return {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers":
      "authorization, x-client-info, apikey, content-type",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
  };
}

function json(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json", ...corsHeaders() },
  });
}

// Vercel serverless function: GET /api/metar?ids=KORD[,CYYZ...]
// Fetches current METARs from aviationweather.gov (worldwide) for the HOT app.
// Same-origin, so the browser needs no CORS proxy. Returns the aviationweather.gov JSON array unchanged.
const IDS_RE = /^[A-Z][A-Z0-9]{3}(,[A-Z][A-Z0-9]{3}){0,9}$/;

module.exports = async function handler(req, res) {
  res.setHeader("Content-Type", "application/json; charset=utf-8");
  if (req.method !== "GET") {
    res.statusCode = 405;
    return res.end(JSON.stringify({ error: "Method not allowed" }));
  }
  const url = new URL(req.url, "http://localhost");
  const ids = (url.searchParams.get("ids") || "").toUpperCase();
  if (!IDS_RE.test(ids)) {
    res.statusCode = 400;
    return res.end(JSON.stringify({ error: "ids must be 1-10 ICAO identifiers" }));
  }
  try {
    const upstream = await fetch(`https://aviationweather.gov/api/data/metar?format=json&ids=${ids}`, {
      headers: { "User-Agent": "hot-2627-app (vercel function)" },
      signal: AbortSignal.timeout(8000),
    });
    const body = upstream.status === 204 ? "[]" : await upstream.text();
    res.statusCode = upstream.ok ? 200 : 502;
    // short edge cache: METARs update roughly hourly, SPECIs any time
    res.setHeader("Cache-Control", upstream.ok ? "public, s-maxage=60, max-age=0" : "no-store");
    return res.end(upstream.ok ? body || "[]" : JSON.stringify({ error: `aviationweather.gov returned HTTP ${upstream.status}` }));
  } catch (e) {
    res.statusCode = 502;
    res.setHeader("Cache-Control", "no-store");
    return res.end(JSON.stringify({ error: "Could not reach aviationweather.gov" }));
  }
};

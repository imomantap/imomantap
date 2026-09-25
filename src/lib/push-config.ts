// VAPID public key is safe to ship to the browser (the private key stays on the server).
export const VAPID_PUBLIC_KEY =
  "BAYFFCCvdWv7VS3NFwQm2eIlA4UCUWnw8Oh5SCbD2FwqoY9bmxlrr6ycTL5AdqYn1f3vImVwQ1hdXhlFhBQ_p2M";

export function urlBase64ToUint8Array(base64String: string): Uint8Array {
  const padding = "=".repeat((4 - (base64String.length % 4)) % 4);
  const base64 = (base64String + padding).replace(/-/g, "+").replace(/_/g, "/");
  const raw = atob(base64);
  const out = new Uint8Array(raw.length);
  for (let i = 0; i < raw.length; i++) out[i] = raw.charCodeAt(i);
  return out;
}

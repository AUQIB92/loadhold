export const SITE_URL =
  process.env.NEXT_PUBLIC_SITE_URL ?? "https://loadhold.arwaalabs.com";

export const CONTACT = "business@arwaalabs.com";
export const ARWAA_URL = "https://arwaalabs.com";
export const VERSION = "1.0";
export const REQUEST_LABEL = "Request a free copy";
export const REQUEST_SUBJECT = "Loadhold — first 100 request";

export function requestMailto() {
  const body = [
    "Hi ArwaaLabs,",
    "",
    "I'd like a free Loadhold copy for the first 100.",
    "",
    "Mac model:",
    "macOS version:",
    "Agents I run (Claude Code, Codex, Cursor, OpenCode):",
    "",
    "Thanks!",
  ].join("\n");

  return `mailto:${CONTACT}?subject=${encodeURIComponent(REQUEST_SUBJECT)}&body=${encodeURIComponent(body)}`;
}

export function mailto(subject: string) {
  return `mailto:${CONTACT}?subject=${encodeURIComponent(subject)}`;
}

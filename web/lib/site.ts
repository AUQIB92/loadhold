export const SITE_URL =
  process.env.NEXT_PUBLIC_SITE_URL ?? "https://loadhold.arwaalabs.com";

export const CONTACT = "business@arwaalabs.com";
export const VERSION = "1.0";
export const DMG = "/download/Loadhold-1.0.dmg";
export const DOWNLOAD_LABEL = "Download Loadhold 1.0";

export function mailto(subject: string) {
  return `mailto:${CONTACT}?subject=${encodeURIComponent(subject)}`;
}

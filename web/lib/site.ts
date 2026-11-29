export const SITE_URL =
  process.env.NEXT_PUBLIC_SITE_URL ?? "https://loadhold.netlify.app";

export const CONTACT = "business@arwaalabs.com";
export const VERSION = "1.0";
export const DMG = "/download/Loadhold-1.0.dmg";
export const DOWNLOAD_LABEL = "Download Loadhold 1.0";
export const REPO_URL = "https://github.com/AUQIB92/loadhold";
export const STAR_URL = REPO_URL;
export const PR_URL = `${REPO_URL}/pulls`;
export const NEW_PR_URL = `${REPO_URL}/compare`;

export function mailto(subject: string) {
  return `mailto:${CONTACT}?subject=${encodeURIComponent(subject)}`;
}

import launch from "@/content/launch.json";

export const FREE_TOTAL = launch.total;
export const FREE_CLAIMED = launch.claimed;
export const FREE_LEFT = Math.max(0, FREE_TOTAL - FREE_CLAIMED);
export const FREE_OPEN = FREE_LEFT > 0;
export const FREE_LABEL = FREE_OPEN
  ? `${FREE_LEFT} of ${FREE_TOTAL} signed builds left`
  : "No free copies left";

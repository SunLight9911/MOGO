export const PANTRY_CATEGORIES = [
  "Мах, уураг",
  "Ногоо, жимс",
  "Сүү, өндөг",
  "Үр тариа",
] as const;

export type PantryCategoryLabel = (typeof PANTRY_CATEGORIES)[number];

const allowed = new Set<string>(PANTRY_CATEGORIES);

export function parsePantryCategory(value: unknown): PantryCategoryLabel {
  if (typeof value === "string" && allowed.has(value)) {
    return value as PantryCategoryLabel;
  }
  throw new Error(
    `Unknown pantry category ${JSON.stringify(value)}. Expected one of: ${PANTRY_CATEGORIES.join(", ")}`,
  );
}

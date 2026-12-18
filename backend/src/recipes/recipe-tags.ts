export const RECIPE_TAGS = [
  "эрүүл",
  "цагаан хоол",
  "хурдан",
  "өглөө",
  "орой",
  "амттан",
  "монгол",
  "итали",
  "ази",
  "махтай",
] as const;

export type RecipeTagName = (typeof RECIPE_TAGS)[number];

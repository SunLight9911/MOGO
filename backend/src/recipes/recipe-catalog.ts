import { parsePantryCategory } from "../pantry/pantry-category";

export type IngredientJson = {
  name: string;
  label: string;
  note: string;
  amount: number;
  unit: string;
};

export type StepJson = {
  title: string;
  body: string;
  timeLabel: string;
  timerSeconds?: number | null;
  tip?: string | null;
};

export const RECIPE_LICENSES = [
  "CC-BY-4.0",
  "CC-BY-SA-3.0",
  "CC-BY-SA-4.0",
  "CC0-1.0",
  "public-domain",
  "MOGO-original",
] as const;

export type RecipeLicense = (typeof RECIPE_LICENSES)[number];

export type RecipeSourceObject = {
  title: string;
  url: string | null;
  author: string | null;
  license: RecipeLicense;
  licenseUrl: string | null;
  modified: boolean;
};

export type RecipeSourceColumns = {
  source: string;
  sourceTitle: string | null;
  sourceUrl: string | null;
  sourceAuthor: string | null;
  sourceLicense: string | null;
  sourceLicenseUrl: string | null;
  sourceModified: boolean | null;
};

const SOURCE_KEYS = [
  "title",
  "url",
  "author",
  "license",
  "licenseUrl",
  "modified",
] as const;

export type RecipeJson = {
  id: string;
  source: string | RecipeSourceObject;
  title: string;
  blurb: string;
  cuisine: string;
  meal: string;
  level: string;
  kcal: number;
  rating: number | null;
  image: string | null;
  portions: string;
  baseServings: number;
  tags: string[];
  ingredients: IngredientJson[];
  steps: StepJson[];
};

function asRecord(value: unknown, label: string): Record<string, unknown> {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    throw new Error(`${label} must be an object`);
  }
  return value as Record<string, unknown>;
}

function requiredString(
  record: Record<string, unknown>,
  key: string,
  label: string,
): string {
  const value = record[key];
  if (typeof value !== "string" || value.length === 0) {
    throw new Error(`${label}.${key} must be a non-empty string`);
  }
  return value;
}

function requiredNumber(
  record: Record<string, unknown>,
  key: string,
  label: string,
): number {
  const value = record[key];
  if (typeof value !== "number" || !Number.isFinite(value)) {
    throw new Error(`${label}.${key} must be a finite number`);
  }
  return value;
}

function optionalNumber(
  record: Record<string, unknown>,
  key: string,
  label: string,
): number | null {
  const value = record[key];
  if (value === undefined || value === null) {
    return null;
  }
  return requiredNumber(record, key, label);
}

function optionalText(
  record: Record<string, unknown>,
  key: string,
  label: string,
): string | null {
  const value = record[key];
  if (value === undefined || value === null || value === "") {
    return null;
  }
  if (typeof value !== "string") {
    throw new Error(`${label}.${key} must be a string or null`);
  }
  return value;
}

function portionsText(
  record: Record<string, unknown>,
  label: string,
): string {
  const value = record.portions;
  if (typeof value === "string" && value.length > 0) {
    return value;
  }
  if (typeof value === "number" && Number.isFinite(value)) {
    return String(value);
  }
  throw new Error(
    `${label}.portions must be a non-empty string or a finite number`,
  );
}

function httpUrl(value: string, label: string): string {
  let parsed: URL;
  try {
    parsed = new URL(value);
  } catch {
    throw new Error(`${label} must be an http(s) URL`);
  }
  if (parsed.protocol !== "http:" && parsed.protocol !== "https:") {
    throw new Error(`${label} must be an http(s) URL`);
  }
  return value;
}

function parseSource(
  value: unknown,
  label: string,
): string | RecipeSourceObject {
  if (typeof value === "string") {
    if (value.length === 0) {
      throw new Error(`${label}.source must be a non-empty string`);
    }
    return value;
  }
  const record = asRecord(value, `${label}.source`);
  const extra = Object.keys(record).filter(
    (key) => !SOURCE_KEYS.includes(key as (typeof SOURCE_KEYS)[number]),
  );
  if (extra.length > 0) {
    throw new Error(
      `${label}.source has unexpected fields: ${extra.join(", ")}`,
    );
  }
  const title = requiredString(record, "title", `${label}.source`);
  const licenseValue = requiredString(record, "license", `${label}.source`);
  if (!RECIPE_LICENSES.includes(licenseValue as RecipeLicense)) {
    throw new Error(
      `${label}.source.license must be one of: ${RECIPE_LICENSES.join(", ")}`,
    );
  }
  const license = licenseValue as RecipeLicense;
  if (typeof record.modified !== "boolean") {
    throw new Error(`${label}.source.modified must be a boolean`);
  }
  const url = nullableHttpUrl(record.url, `${label}.source.url`);
  const licenseUrl = nullableHttpUrl(
    record.licenseUrl,
    `${label}.source.licenseUrl`,
  );
  const author = nullableText(record.author, `${label}.source.author`);
  if (license === "MOGO-original") {
    if (url !== null || author !== null || licenseUrl !== null) {
      throw new Error(
        `${label}.source keeps url, author, and licenseUrl null for MOGO-original`,
      );
    }
  } else if (url === null || author === null || licenseUrl === null) {
    throw new Error(
      `${label}.source requires url, author, and licenseUrl for ${license}`,
    );
  }
  return {
    title,
    url,
    author,
    license,
    licenseUrl,
    modified: record.modified,
  };
}

function nullableText(value: unknown, label: string): string | null {
  if (value === null) {
    return null;
  }
  if (typeof value !== "string" || value.length === 0) {
    throw new Error(`${label} must be a non-empty string or null`);
  }
  return value;
}

function nullableHttpUrl(value: unknown, label: string): string | null {
  if (value === null) {
    return null;
  }
  if (typeof value !== "string" || value.length === 0) {
    throw new Error(`${label} must be an http(s) URL or null`);
  }
  return httpUrl(value, label);
}

export function recipeSourceColumns(
  source: string | RecipeSourceObject,
): RecipeSourceColumns {
  if (typeof source === "string") {
    return {
      source,
      sourceTitle: null,
      sourceUrl: null,
      sourceAuthor: null,
      sourceLicense: null,
      sourceLicenseUrl: null,
      sourceModified: null,
    };
  }
  return {
    source: source.url ?? source.title,
    sourceTitle: source.title,
    sourceUrl: source.url,
    sourceAuthor: source.author,
    sourceLicense: source.license,
    sourceLicenseUrl: source.licenseUrl,
    sourceModified: source.modified,
  };
}

function parseIngredient(value: unknown, label: string): IngredientJson {
  const record = asRecord(value, label);
  const note = record.note;
  return {
    name: requiredString(record, "name", label),
    label: requiredString(record, "label", label),
    note: typeof note === "string" ? note : "",
    amount: requiredNumber(record, "amount", label),
    unit: requiredString(record, "unit", label),
  };
}

function parseStep(value: unknown, label: string): StepJson {
  const record = asRecord(value, label);
  const timerSeconds = record.timerSeconds;
  const tip = record.tip;
  return {
    title: requiredString(record, "title", label),
    body: requiredString(record, "body", label),
    timeLabel: requiredString(record, "timeLabel", label),
    timerSeconds:
      timerSeconds === undefined || timerSeconds === null
        ? null
        : requiredNumber(record, "timerSeconds", label),
    tip: typeof tip === "string" ? tip : null,
  };
}

export function parseRecipe(value: unknown, index: number): RecipeJson {
  const label = `recipes[${index}]`;
  const record = asRecord(value, label);
  const tags = record.tags;
  const ingredients = record.ingredients;
  const steps = record.steps;
  if (!Array.isArray(tags) || tags.some((tag) => typeof tag !== "string")) {
    throw new Error(`${label}.tags must be a string array`);
  }
  if (!Array.isArray(ingredients) || ingredients.length === 0) {
    throw new Error(`${label}.ingredients must be a non-empty array`);
  }
  if (!Array.isArray(steps) || steps.length === 0) {
    throw new Error(`${label}.steps must be a non-empty array`);
  }
  if ("category" in record && record.category !== undefined) {
    parsePantryCategory(record.category);
  }
  return {
    id: requiredString(record, "id", label),
    source: parseSource(record.source, label),
    title: requiredString(record, "title", label),
    blurb: requiredString(record, "blurb", label),
    cuisine: requiredString(record, "cuisine", label),
    meal: requiredString(record, "meal", label),
    level: requiredString(record, "level", label),
    kcal: requiredNumber(record, "kcal", label),
    rating: optionalNumber(record, "rating", label),
    image: optionalText(record, "image", label),
    portions: portionsText(record, label),
    baseServings: requiredNumber(record, "baseServings", label),
    tags,
    ingredients: ingredients.map((item, ingredientIndex) =>
      parseIngredient(item, `${label}.ingredients[${ingredientIndex}]`),
    ),
    steps: steps.map((item, stepIndex) =>
      parseStep(item, `${label}.steps[${stepIndex}]`),
    ),
  };
}

export function parseCatalog(raw: string): RecipeJson[] {
  const parsed: unknown = JSON.parse(raw);
  const list = Array.isArray(parsed)
    ? parsed
    : asRecord(parsed, "catalog").recipes;
  if (!Array.isArray(list)) {
    throw new Error("Recipe file must be an array or { recipes: [] }");
  }
  const recipes = list.map((item, index) => parseRecipe(item, index));
  const seen = new Set<string>();
  for (const recipe of recipes) {
    if (seen.has(recipe.id)) {
      throw new Error(`Duplicate recipe id ${recipe.id}`);
    }
    seen.add(recipe.id);
  }
  return recipes;
}

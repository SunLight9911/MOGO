import { readFile } from "node:fs/promises";
import path from "node:path";
import { PrismaPg } from "@prisma/adapter-pg";
import { PrismaClient } from "../src/generated/prisma/client";
import { assertQuickTag } from "../src/recipes/recipe-minutes";

const catalogPath = path.resolve(
  __dirname,
  "../../content/recipes/recipes.json",
);
const fixturePath = path.resolve(__dirname, "fixtures/recipes.json");

type IngredientJson = {
  name: string;
  label: string;
  note: string;
  amount: number;
  unit: string;
};

type StepJson = {
  title: string;
  body: string;
  timeLabel: string;
  timerSeconds?: number | null;
  tip?: string | null;
};

type RecipeJson = {
  id: string;
  source: string;
  title: string;
  blurb: string;
  cuisine: string;
  meal: string;
  level: string;
  kcal: number;
  rating: number;
  image: string;
  portions: string;
  baseServings: number;
  tags: string[];
  ingredients: IngredientJson[];
  steps: StepJson[];
};

function isEnoent(error: unknown): boolean {
  return (
    typeof error === "object" &&
    error !== null &&
    "code" in error &&
    (error as { code: unknown }).code === "ENOENT"
  );
}

function asRecord(value: unknown, label: string): Record<string, unknown> {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    throw new Error(`${label} must be an object`);
  }
  return value as Record<string, unknown>;
}

function requiredString(record: Record<string, unknown>, key: string, label: string): string {
  const value = record[key];
  if (typeof value !== "string" || value.length === 0) {
    throw new Error(`${label}.${key} must be a non-empty string`);
  }
  return value;
}

function requiredNumber(record: Record<string, unknown>, key: string, label: string): number {
  const value = record[key];
  if (typeof value !== "number" || !Number.isFinite(value)) {
    throw new Error(`${label}.${key} must be a finite number`);
  }
  return value;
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

function parseRecipe(value: unknown, index: number): RecipeJson {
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
  return {
    id: requiredString(record, "id", label),
    source: requiredString(record, "source", label),
    title: requiredString(record, "title", label),
    blurb: requiredString(record, "blurb", label),
    cuisine: requiredString(record, "cuisine", label),
    meal: requiredString(record, "meal", label),
    level: requiredString(record, "level", label),
    kcal: requiredNumber(record, "kcal", label),
    rating: requiredNumber(record, "rating", label),
    image: requiredString(record, "image", label),
    portions: requiredString(record, "portions", label),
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

function parseCatalog(raw: string): RecipeJson[] {
  const parsed: unknown = JSON.parse(raw);
  const list = Array.isArray(parsed)
    ? parsed
    : asRecord(parsed, "catalog").recipes;
  if (!Array.isArray(list)) {
    throw new Error("Recipe file must be an array or { recipes: [] }");
  }
  return list.map((item, index) => parseRecipe(item, index));
}

async function loadRecipes(): Promise<{ recipes: RecipeJson[]; from: string }> {
  try {
    const raw = await readFile(catalogPath, "utf8");
    return { recipes: parseCatalog(raw), from: catalogPath };
  } catch (error) {
    if (!isEnoent(error)) {
      throw error;
    }
    const raw = await readFile(fixturePath, "utf8");
    return { recipes: parseCatalog(raw), from: fixturePath };
  }
}

async function main(): Promise<void> {
  const connectionString = process.env.DATABASE_URL;
  if (!connectionString) {
    throw new Error("DATABASE_URL is not set");
  }
  const prisma = new PrismaClient({ adapter: new PrismaPg(connectionString) });
  const { recipes, from } = await loadRecipes();
  for (const recipe of recipes) {
    assertQuickTag(recipe);
  }
  try {
    await prisma.$transaction(async (tx) => {
      for (const recipe of recipes) {
        const data = {
          source: recipe.source,
          title: recipe.title,
          blurb: recipe.blurb,
          cuisine: recipe.cuisine,
          meal: recipe.meal,
          level: recipe.level,
          kcal: recipe.kcal,
          rating: recipe.rating,
          image: recipe.image,
          portions: recipe.portions,
          baseServings: recipe.baseServings,
        };
        await tx.recipe.upsert({
          where: { id: recipe.id },
          create: { id: recipe.id, ...data },
          update: data,
        });
        await tx.ingredient.deleteMany({ where: { recipeId: recipe.id } });
        await tx.recipeStep.deleteMany({ where: { recipeId: recipe.id } });
        await tx.recipeTag.deleteMany({ where: { recipeId: recipe.id } });
        await tx.ingredient.createMany({
          data: recipe.ingredients.map((ingredient, position) => ({
            recipeId: recipe.id,
            position,
            name: ingredient.name,
            label: ingredient.label,
            note: ingredient.note,
            amount: ingredient.amount,
            unit: ingredient.unit,
          })),
        });
        await tx.recipeStep.createMany({
          data: recipe.steps.map((step, position) => ({
            recipeId: recipe.id,
            position,
            title: step.title,
            body: step.body,
            timeLabel: step.timeLabel,
            timerSeconds: step.timerSeconds ?? null,
            tip: step.tip ?? null,
          })),
        });
        await tx.recipeTag.createMany({
          data: recipe.tags.map((tag) => ({ recipeId: recipe.id, tag })),
        });
      }
    });
  } finally {
    await prisma.$disconnect();
  }
  console.log(`Seeded ${recipes.length} recipes from ${from}`);
}

main().catch((error: unknown) => {
  console.error(error);
  process.exitCode = 1;
});

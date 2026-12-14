import { readFile } from "node:fs/promises";
import path from "node:path";
import { PrismaPg } from "@prisma/adapter-pg";
import { PrismaClient } from "../src/generated/prisma/client";
import {
  parseCatalog,
  recipeSourceColumns,
} from "../src/recipes/recipe-catalog";
import { assertQuickTag } from "../src/recipes/recipe-minutes";

const catalogPath = path.resolve(
  __dirname,
  "../../content/recipes/recipes.json",
);
const fixturePath = path.resolve(__dirname, "fixtures/recipes.json");

function isEnoent(error: unknown): boolean {
  return (
    typeof error === "object" &&
    error !== null &&
    "code" in error &&
    (error as { code: unknown }).code === "ENOENT"
  );
}

async function loadRecipes(): Promise<{
  recipes: ReturnType<typeof parseCatalog>;
  from: string;
}> {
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
          ...recipeSourceColumns(recipe.source),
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

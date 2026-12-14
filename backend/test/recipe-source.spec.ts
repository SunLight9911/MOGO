import { readFileSync } from "node:fs";
import path from "node:path";
import { PrismaPg } from "@prisma/adapter-pg";
import { PrismaClient } from "../src/generated/prisma/client";
import {
  parseCatalog,
  parseRecipe,
  recipeSourceColumns,
} from "../src/recipes/recipe-catalog";
import { assertQuickTag } from "../src/recipes/recipe-minutes";

const step = {
  title: "Боох",
  body: "Болгоно.",
  timeLabel: "10 мин",
  timerSeconds: 600,
};

function recipe(source: unknown) {
  return {
    id: "bansh",
    source,
    title: "Банш",
    blurb: "Жишээ.",
    cuisine: "Монгол амт",
    meal: "Оройн хоол",
    level: "Хялбар",
    kcal: 400,
    portions: 4,
    baseServings: 4,
    tags: ["махтай"],
    ingredients: [
      { name: "мах", label: "Мах", note: "", amount: 500, unit: "г" },
    ],
    steps: [step],
  };
}

const attributed = {
  title: "Cookbook:Example",
  url: "https://en.wikibooks.org/wiki/Cookbook:Example",
  author: "Wikibooks contributors",
  license: "CC-BY-SA-4.0",
  licenseUrl: "https://creativecommons.org/licenses/by-sa/4.0/",
  modified: true,
};

describe("recipe source", () => {
  it("keeps a legacy string source", () => {
    const parsed = parseRecipe(recipe("fixture"), 0);
    expect(parsed.source).toBe("fixture");
    expect(recipeSourceColumns(parsed.source)).toEqual({
      source: "fixture",
      sourceTitle: null,
      sourceUrl: null,
      sourceAuthor: null,
      sourceLicense: null,
      sourceLicenseUrl: null,
      sourceModified: null,
    });
  });

  it("accepts an attribution object and rejects a bad shape", () => {
    const parsed = parseRecipe(recipe(attributed), 0);
    expect(parsed.source).toEqual(attributed);
    expect(() => parseRecipe(recipe(12), 0)).toThrow(/source must be an object/);
    expect(() =>
      parseRecipe(recipe({ ...attributed, url: "not a url" }), 0),
    ).toThrow(/http\(s\) URL/);
    expect(() =>
      parseRecipe(recipe({ ...attributed, modified: "2026-12-14" }), 0),
    ).toThrow(/modified must be a boolean/);
    expect(() =>
      parseRecipe(
        recipe({
          title: "MOGO",
          url: "https://example.com",
          author: null,
          license: "MOGO-original",
          licenseUrl: null,
          modified: false,
        }),
        0,
      ),
    ).toThrow(/MOGO-original/);
  });

  it("parses the #18 and #19 catalogs", () => {
    const batch18 = parseCatalog(
      readFileSync(
        path.resolve(__dirname, "fixtures/recipes-18.json"),
        "utf8",
      ),
    );
    const batch19 = parseCatalog(
      readFileSync(
        path.resolve(__dirname, "fixtures/recipes-19.json"),
        "utf8",
      ),
    );
    expect(batch18).toHaveLength(50);
    expect(batch19).toHaveLength(100);
    for (const recipe of [...batch18, ...batch19]) {
      expect(typeof recipe.source).toBe("object");
      assertQuickTag(recipe);
    }
  });
});

describe("recipe source seed", () => {
  const connectionString = process.env.DATABASE_URL;
  if (!connectionString) {
    throw new Error("DATABASE_URL is required to seed recipe sources");
  }
  const prisma = new PrismaClient({
    adapter: new PrismaPg(connectionString),
  });

  afterAll(async () => {
    await prisma.$disconnect();
  });

  async function seedFile(file: string): Promise<number> {
    const recipes = parseCatalog(
      readFileSync(path.resolve(__dirname, "fixtures", file), "utf8"),
    );
    for (const recipe of recipes) {
      assertQuickTag(recipe);
    }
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
      }
    });
    return recipes.length;
  }

  it("seeds both catalogs and a legacy string without duplicating rows", async () => {
    const legacy = parseRecipe(
      { ...recipe("https://example.com/old"), id: "legacysource" },
      0,
    );
    const legacyData = {
      ...recipeSourceColumns(legacy.source),
      title: legacy.title,
      blurb: legacy.blurb,
      cuisine: legacy.cuisine,
      meal: legacy.meal,
      level: legacy.level,
      kcal: legacy.kcal,
      rating: legacy.rating,
      image: legacy.image,
      portions: legacy.portions,
      baseServings: legacy.baseServings,
    };
    await prisma.recipe.upsert({
      where: { id: legacy.id },
      create: { id: legacy.id, ...legacyData },
      update: legacyData,
    });

    const count18 = await seedFile("recipes-18.json");
    const count19 = await seedFile("recipes-19.json");
    await seedFile("recipes-19.json");

    const stored = await prisma.recipe.findMany({
      select: { id: true, source: true, sourceTitle: true, sourceLicense: true },
    });
    const byId = new Map(stored.map((row) => [row.id, row]));
    expect(count18).toBe(50);
    expect(count19).toBe(100);
    expect(byId.get("legacysource")?.source).toBe("https://example.com/old");
    expect(byId.get("legacysource")?.sourceTitle).toBeNull();

    const batch19 = parseCatalog(
      readFileSync(
        path.resolve(__dirname, "fixtures/recipes-19.json"),
        "utf8",
      ),
    );
    const original = batch19.find(
      (item) =>
        typeof item.source === "object" &&
        item.source.license === "MOGO-original",
    );
    const attributed = batch19.find(
      (item) =>
        typeof item.source === "object" &&
        item.source.license === "CC-BY-SA-4.0",
    );
    if (
      original === undefined ||
      attributed === undefined ||
      typeof original.source === "string" ||
      typeof attributed.source === "string"
    ) {
      throw new Error("catalog fixtures did not include both source kinds");
    }
    expect(byId.get(original.id)?.source).toBe(original.source.title);
    expect(byId.get(original.id)?.sourceLicense).toBe("MOGO-original");
    expect(byId.get(attributed.id)?.source).toBe(attributed.source.url);
    expect(byId.get(attributed.id)?.sourceLicense).toBe("CC-BY-SA-4.0");
    expect(stored.filter((row) => batch19.some((item) => item.id === row.id))).toHaveLength(100);
  });
});

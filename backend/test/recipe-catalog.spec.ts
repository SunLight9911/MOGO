import { readFileSync } from "node:fs";
import path from "node:path";
import { parseCatalog, parseRecipe } from "../src/recipes/recipe-catalog";

const step = {
  title: "Боох",
  body: "Болгоно.",
  timeLabel: "10 мин",
  timerSeconds: 600,
};

describe("recipe catalog parsing", () => {
  it("stores a missing rating and image as null and keeps an integer portions value as text", () => {
    const recipe = parseRecipe(
      {
        id: "bansh",
        source: "https://www.mongolfood.info/example",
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
      },
      0,
    );

    expect(recipe.rating).toBeNull();
    expect(recipe.image).toBeNull();
    expect(recipe.portions).toBe("4");
  });

  it("keeps a display-string portions value and a real rating", () => {
    const recipe = parseRecipe(
      {
        id: "pasta",
        source: "fixture",
        title: "Паста",
        blurb: "Жишээ.",
        cuisine: "Итали зоог",
        meal: "Оройн хоол",
        level: "Хялбар",
        kcal: 580,
        rating: 4.9,
        image: "https://example.com/recipes/pasta.jpg",
        portions: "2 хүний порц",
        baseServings: 2,
        tags: ["итали"],
        ingredients: [
          { name: "паста", label: "Паста", note: "", amount: 200, unit: "г" },
        ],
        steps: [step],
      },
      0,
    );

    expect(recipe.rating).toBe(4.9);
    expect(recipe.image).toBe("https://example.com/recipes/pasta.jpg");
    expect(recipe.portions).toBe("2 хүний порц");
  });

  it("rejects an unknown pantry category on a catalog row", () => {
    expect(() =>
      parseRecipe(
        {
          id: "bansh",
          source: "fixture",
          title: "Банш",
          blurb: "Жишээ.",
          cuisine: "Монгол амт",
          meal: "Оройн хоол",
          level: "Хялбар",
          kcal: 400,
          portions: 4,
          baseServings: 4,
          category: "Бусад",
          tags: ["махтай"],
          ingredients: [
            { name: "мах", label: "Мах", note: "", amount: 500, unit: "г" },
          ],
          steps: [step],
        },
        0,
      ),
    ).toThrow(/Unknown pantry category "Бусад"/);
  });

  it("rejects a duplicate recipe id", () => {
    const recipe = {
      id: "bansh",
      source: "fixture",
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
    expect(() => parseCatalog(JSON.stringify([recipe, recipe]))).toThrow(
      /Duplicate recipe id bansh/,
    );
  });

  it("parses the fixture catalog", () => {
    const raw = readFileSync(
      path.resolve(__dirname, "../prisma/fixtures/recipes.json"),
      "utf8",
    );
    const recipes = parseCatalog(raw);
    expect(recipes).toHaveLength(1);
    expect(recipes[0]?.rating).toBe(4.9);
    expect(recipes[0]?.image).toBe("https://example.com/recipes/pasta.jpg");
  });
});

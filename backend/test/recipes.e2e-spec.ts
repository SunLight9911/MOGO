import { INestApplication } from "@nestjs/common";
import { PrismaPg } from "@prisma/adapter-pg";
import request from "supertest";
import { PrismaClient } from "../src/generated/prisma/client";
import { createApp } from "./create-app";

describe("recipes", () => {
  let app: INestApplication;
  let prisma: PrismaClient;
  const ids = ["qaalpha", "qabeta", "qagamma"];

  beforeAll(async () => {
    app = await createApp();
    prisma = new PrismaClient({
      adapter: new PrismaPg(process.env.DATABASE_URL ?? ""),
    });
    await prisma.recipe.deleteMany({ where: { id: { in: ids } } });
    await prisma.recipe.create({
      data: {
        id: "qaalpha",
        source: "fixture",
        title: "Банш туршилт",
        blurb: "Хурдан өглөө",
        cuisine: "Монгол амт",
        meal: "Өглөөний цай",
        level: "Хялбар",
        kcal: 100,
        portions: "1",
        baseServings: 1,
        ingredients: {
          create: [
            {
              position: 0,
              name: "гурил",
              label: "Гурил",
              note: "",
              amount: 50,
              unit: "г",
            },
          ],
        },
        steps: {
          create: [
            {
              position: 0,
              title: "Холь",
              body: "Холино.",
              timeLabel: "1 мин",
              timerSeconds: 60,
            },
          ],
        },
        tags: { create: [{ tag: "өглөө" }, { tag: "монгол" }] },
      },
    });
    await prisma.recipe.create({
      data: {
        id: "qabeta",
        source: "MOGO",
        sourceTitle: "MOGO",
        sourceUrl: null,
        sourceAuthor: null,
        sourceLicense: "MOGO-original",
        sourceLicenseUrl: null,
        sourceModified: false,
        title: "Удаан шөл",
        blurb: "Оройн хоол",
        cuisine: "Монгол амт",
        meal: "Оройн хоол",
        level: "Дунд",
        kcal: 300,
        portions: "4",
        baseServings: 4,
        ingredients: {
          create: [
            {
              position: 0,
              name: "мах",
              label: "Мах",
              note: "",
              amount: 200,
              unit: "г",
            },
          ],
        },
        steps: {
          create: [
            {
              position: 0,
              title: "Чана",
              body: "Чанана.",
              timeLabel: "30 мин",
              timerSeconds: 1800,
            },
          ],
        },
        tags: { create: [{ tag: "орой" }] },
      },
    });
    await prisma.recipe.create({
      data: {
        id: "qagamma",
        source: "https://en.wikibooks.org/wiki/Cookbook:Example",
        sourceTitle: "Cookbook:Example",
        sourceUrl: "https://en.wikibooks.org/wiki/Cookbook:Example",
        sourceAuthor: "Wikibooks contributors",
        sourceLicense: "CC-BY-SA-4.0",
        sourceLicenseUrl: "https://creativecommons.org/licenses/by-sa/4.0/",
        sourceModified: true,
        title: "Гурилан жишээ",
        blurb: "Хайлт",
        cuisine: "Итали зоог",
        meal: "Өдрийн хоол",
        level: "Хялбар",
        kcal: 200,
        portions: "2",
        baseServings: 2,
        ingredients: {
          create: [
            {
              position: 0,
              name: "гурил",
              label: "Гурил",
              note: "",
              amount: 80,
              unit: "г",
            },
          ],
        },
        steps: {
          create: [
            {
              position: 0,
              title: "Жигнэ",
              body: "Жигнэнэ.",
              timeLabel: "10 мин",
              timerSeconds: 600,
            },
          ],
        },
        tags: { create: [{ tag: "итали" }] },
      },
    });
  });

  afterAll(async () => {
    await prisma.recipe.deleteMany({ where: { id: { in: ids } } });
    await prisma.$disconnect();
    await app?.close();
  });

  it("filters, searches, paginates, and reads one recipe", async () => {
    const page = await request(app.getHttpServer())
      .get("/v1/recipes")
      .query({ q: "Банш туршилт", limit: 10 });
    expect(page.status).toBe(200);
    expect(page.body.items.map((item: { id: string }) => item.id)).toContain(
      "qaalpha",
    );
    const alpha = page.body.items.find(
      (item: { id: string }) => item.id === "qaalpha",
    );
    expect(alpha.minutes).toBe(1);
    expect(alpha.source).toBe("fixture");
    expect(alpha.favorite).toBe(false);

    const tagged = await request(app.getHttpServer())
      .get("/v1/recipes")
      .query({ tags: ["өглөө", "монгол"], ingredientMatch: "all", ingredients: ["гурил"] });
    expect(tagged.status).toBe(200);
    expect(tagged.body.items.map((item: { id: string }) => item.id)).toContain(
      "qaalpha",
    );
    expect(tagged.body.items.map((item: { id: string }) => item.id)).not.toContain(
      "qabeta",
    );

    const quick = await request(app.getHttpServer())
      .get("/v1/recipes")
      .query({ maxMinutes: 20, meal: "Өглөөний цай" });
    expect(quick.body.items.map((item: { id: string }) => item.id)).toContain(
      "qaalpha",
    );
    expect(quick.body.items.map((item: { id: string }) => item.id)).not.toContain(
      "qabeta",
    );

    const paged = await request(app.getHttpServer())
      .get("/v1/recipes")
      .query({ q: "туршилт", page: 1, limit: 1 });
    expect(paged.body.page).toBe(1);
    expect(paged.body.limit).toBe(1);
    expect(paged.body.total).toBeGreaterThanOrEqual(1);

    const detail = await request(app.getHttpServer()).get(
      "/v1/recipes/qagamma",
    );
    expect(detail.status).toBe(200);
    expect(detail.body.source).toEqual({
      title: "Cookbook:Example",
      url: "https://en.wikibooks.org/wiki/Cookbook:Example",
      author: "Wikibooks contributors",
      license: "CC-BY-SA-4.0",
      licenseUrl: "https://creativecommons.org/licenses/by-sa/4.0/",
      modified: true,
    });
    expect(detail.body.minutes).toBe(10);

    const original = await request(app.getHttpServer()).get(
      "/v1/recipes/qabeta",
    );
    expect(original.body.source.license).toBe("MOGO-original");
    expect(original.body.source.url).toBeNull();

    const missing = await request(app.getHttpServer()).get(
      "/v1/recipes/doesnotexist",
    );
    expect(missing.status).toBe(404);
    expect(missing.body.error.code).toBe("recipe_not_found");

    const badId = await request(app.getHttpServer()).get("/v1/recipes/Bad-Id");
    expect(badId.status).toBe(400);
    expect(badId.body.error.code).toBe("validation_error");

    const tooManyTags = await request(app.getHttpServer())
      .get("/v1/recipes")
      .query({ tags: Array.from({ length: 11 }, () => "монгол") });
    expect(tooManyTags.status).toBe(400);
    expect(tooManyTags.body.error.code).toBe("validation_error");

    const tooManyIngredients = await request(app.getHttpServer())
      .get("/v1/recipes")
      .query({ ingredients: Array.from({ length: 41 }, (_, index) => `n${index}`) });
    expect(tooManyIngredients.status).toBe(400);
    expect(tooManyIngredients.body.error.code).toBe("validation_error");

    const missingRoute = await request(app.getHttpServer()).get(
      "/v1/does-not-exist",
    );
    expect(missingRoute.status).toBe(404);
    expect(missingRoute.body.error.code).toBe("not_found");

    const badJson = await request(app.getHttpServer())
      .post("/v1/auth/login")
      .set("Content-Type", "application/json")
      .send("{");
    expect(badJson.status).toBe(400);
    expect(badJson.body.error.code).toBe("validation_error");

    const favorites = await request(app.getHttpServer())
      .get("/v1/recipes")
      .query({ favorite: true });
    expect(favorites.status).toBe(401);
    expect(favorites.body.error.code).toBe("unauthorized");
  });
});

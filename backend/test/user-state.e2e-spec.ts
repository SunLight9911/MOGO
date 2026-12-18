import { INestApplication } from "@nestjs/common";
import { PrismaPg } from "@prisma/adapter-pg";
import request from "supertest";
import { PrismaClient } from "../src/generated/prisma/client";
import { createApp } from "./create-app";

const WEEK = "2026-12-07";

describe("user state", () => {
  let app: INestApplication;
  let prisma: PrismaClient;
  let tokenA = "";
  let tokenB = "";

  beforeAll(async () => {
    app = await createApp();
    prisma = new PrismaClient({
      adapter: new PrismaPg(process.env.DATABASE_URL ?? ""),
    });
    const ids = ["statealpha", "statebeta"];
    await prisma.mealSlot.deleteMany({ where: { recipeId: { in: ids } } });
    await prisma.groceryItem.deleteMany({ where: { recipeId: { in: ids } } });
    await prisma.favorite.deleteMany({ where: { recipeId: { in: ids } } });
    await prisma.recipe.deleteMany({ where: { id: { in: ids } } });
    await prisma.recipe.create({
      data: {
        id: "statealpha",
        source: "fixture",
        title: "Туршилтын гурил",
        blurb: "Жишээ",
        cuisine: "Монгол амт",
        meal: "Оройн хоол",
        level: "Хялбар",
        kcal: 100,
        portions: "2",
        baseServings: 2,
        ingredients: {
          create: [
            {
              position: 0,
              name: "гурил",
              label: "Гурил",
              note: "шигшсэн",
              amount: 100,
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
        tags: { create: [{ tag: "монгол" }] },
      },
    });
    await prisma.recipe.create({
      data: {
        id: "statebeta",
        source: "fixture",
        title: "Туршилтын мах",
        blurb: "Жишээ",
        cuisine: "Монгол амт",
        meal: "Оройн хоол",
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
              note: "нэмэлт",
              amount: 150,
              unit: "г",
            },
            {
              position: 1,
              name: "мах",
              label: "Мах",
              note: "",
              amount: 1,
              unit: "ш",
            },
          ],
        },
        steps: {
          create: [
            {
              position: 0,
              title: "Чана",
              body: "Чанана.",
              timeLabel: "1 мин",
              timerSeconds: 60,
            },
          ],
        },
        tags: { create: [{ tag: "махтай" }] },
      },
    });
    tokenA = await register("state-a");
    tokenB = await register("state-b");
  });

  afterAll(async () => {
    const ids = ["statealpha", "statebeta"];
    await prisma.mealSlot.deleteMany({ where: { recipeId: { in: ids } } });
    await prisma.groceryItem.deleteMany({ where: { recipeId: { in: ids } } });
    await prisma.favorite.deleteMany({ where: { recipeId: { in: ids } } });
    await prisma.recipe.deleteMany({ where: { id: { in: ids } } });
    await prisma.$disconnect();
    await app?.close();
  });

  async function register(prefix: string): Promise<string> {
    const response = await request(app.getHttpServer())
      .post("/v1/auth/register")
      .send({
        email: `${prefix}-${Date.now()}@example.com`,
        password: "correct-horse",
      });
    expect(response.status).toBe(201);
    return response.body.tokens.accessToken as string;
  }

  it("keeps favorites private and idempotent", async () => {
    const saved = await request(app.getHttpServer())
      .put("/v1/favorites/statealpha")
      .set("Authorization", `Bearer ${tokenA}`);
    expect(saved.status).toBe(200);
    expect(saved.body.favorite).toBe(true);
    expect(saved.body.id).toBe("statealpha");

    const again = await request(app.getHttpServer())
      .put("/v1/favorites/statealpha")
      .set("Authorization", `Bearer ${tokenA}`);
    expect(again.status).toBe(200);

    const mine = await request(app.getHttpServer())
      .get("/v1/favorites")
      .set("Authorization", `Bearer ${tokenA}`);
    expect(mine.status).toBe(200);
    expect(mine.body.items.map((item: { id: string }) => item.id)).toContain(
      "statealpha",
    );
    expect(mine.body.items.every((item: { favorite: boolean }) => item.favorite)).toBe(
      true,
    );

    const theirs = await request(app.getHttpServer())
      .get("/v1/favorites")
      .set("Authorization", `Bearer ${tokenB}`);
    expect(theirs.body.items.map((item: { id: string }) => item.id)).not.toContain(
      "statealpha",
    );

    const missing = await request(app.getHttpServer())
      .put("/v1/favorites/missingrecipe")
      .set("Authorization", `Bearer ${tokenA}`);
    expect(missing.status).toBe(404);
    expect(missing.body.error.code).toBe("recipe_not_found");

    const removed = await request(app.getHttpServer())
      .delete("/v1/favorites/statealpha")
      .set("Authorization", `Bearer ${tokenA}`);
    expect(removed.status).toBe(204);
    const removedAgain = await request(app.getHttpServer())
      .delete("/v1/favorites/statealpha")
      .set("Authorization", `Bearer ${tokenA}`);
    expect(removedAgain.status).toBe(204);
  });

  it("stores a private week and rejects a non-Monday", async () => {
    const badDay = await request(app.getHttpServer())
      .get("/v1/meal-plans/2026-12-08")
      .set("Authorization", `Bearer ${tokenA}`);
    expect(badDay.status).toBe(400);
    expect(badDay.body.error.code).toBe("validation_error");

    const empty = await request(app.getHttpServer())
      .get(`/v1/meal-plans/${WEEK}`)
      .set("Authorization", `Bearer ${tokenA}`);
    expect(empty.status).toBe(200);
    expect(empty.body.days).toHaveLength(7);
    expect(empty.body.days[0].date).toBe(WEEK);
    expect(empty.body.days[0].slots).toEqual([]);

    const created = await request(app.getHttpServer())
      .post(`/v1/meal-plans/${WEEK}/slots`)
      .set("Authorization", `Bearer ${tokenA}`)
      .send({
        date: WEEK,
        meal: "Оройн хоол",
        time: "18:30",
        recipeId: "statealpha",
      });
    expect(created.status).toBe(201);
    const slotId = created.body.id as string;

    const other = await request(app.getHttpServer())
      .patch(`/v1/meal-plans/${WEEK}/slots/${slotId}`)
      .set("Authorization", `Bearer ${tokenB}`)
      .send({ time: "19:00" });
    expect(other.status).toBe(404);

    const updated = await request(app.getHttpServer())
      .patch(`/v1/meal-plans/${WEEK}/slots/${slotId}`)
      .set("Authorization", `Bearer ${tokenA}`)
      .send({ time: "19:00", recipeId: "statebeta" });
    expect(updated.status).toBe(200);
    expect(updated.body.time).toBe("19:00");
    expect(updated.body.recipeId).toBe("statebeta");

    const replaced = await request(app.getHttpServer())
      .put(`/v1/meal-plans/${WEEK}`)
      .set("Authorization", `Bearer ${tokenA}`)
      .send({
        days: ["2026-12-07", "2026-12-08", "2026-12-09", "2026-12-10", "2026-12-11", "2026-12-12", "2026-12-13"].map(
          (date) => ({
            date,
            slots:
              date === WEEK
                ? [
                    {
                      date,
                      meal: "Оройн хоол",
                      time: "18:00",
                      recipeId: "statealpha",
                    },
                    {
                      date,
                      meal: "Зууш",
                      time: "16:00",
                      recipeId: "statebeta",
                    },
                  ]
                : [],
          }),
        ),
      });
    expect(replaced.status).toBe(200);
    expect(replaced.body.days[0].slots).toHaveLength(2);

    const hidden = await request(app.getHttpServer())
      .get(`/v1/meal-plans/${WEEK}`)
      .set("Authorization", `Bearer ${tokenB}`);
    expect(hidden.body.days[0].slots).toEqual([]);

    const unknownRecipe = await request(app.getHttpServer())
      .post(`/v1/meal-plans/${WEEK}/slots`)
      .set("Authorization", `Bearer ${tokenA}`)
      .send({
        date: WEEK,
        meal: "Зууш",
        time: "15:00",
        recipeId: "missingrecipe",
      });
    expect(unknownRecipe.status).toBe(404);
    expect(unknownRecipe.body.error.code).toBe("recipe_not_found");
  });

  it("imports grocery rows with merge and replace without crossing users", async () => {
    const manual = await request(app.getHttpServer())
      .post("/v1/grocery-items")
      .set("Authorization", `Bearer ${tokenA}`)
      .send({
        name: "Сонгино",
        note: "",
        amount: "2 ш",
        group: "Ногоо, жимс",
      });
    expect(manual.status).toBe(201);
    expect(manual.body.origin).toBe("manual");
    const manualId = manual.body.id as string;

    const otherList = await request(app.getHttpServer())
      .get("/v1/grocery-items")
      .set("Authorization", `Bearer ${tokenB}`);
    expect(otherList.body).toEqual([]);

    const stolen = await request(app.getHttpServer())
      .patch(`/v1/grocery-items/${manualId}`)
      .set("Authorization", `Bearer ${tokenB}`)
      .send({ checked: true });
    expect(stolen.status).toBe(404);

    const merged = await request(app.getHttpServer())
      .post(`/v1/meal-plans/${WEEK}/grocery-items`)
      .query({ mode: "merge" })
      .set("Authorization", `Bearer ${tokenA}`);
    expect(merged.status).toBe(200);
    expect(merged.body.mode).toBe("merge");
    expect(merged.body.created).toBe(2);
    expect(merged.body.skipped).toBe(0);
    const flour = merged.body.items.find(
      (item: { ingredientName: string }) => item.ingredientName === "гурил",
    );
    expect(flour.amount).toBe("250 г");
    expect(flour.group).toBe("Жороос");
    expect(flour.checked).toBe(false);

    const repeated = await request(app.getHttpServer())
      .post(`/v1/meal-plans/${WEEK}/grocery-items`)
      .query({ mode: "merge" })
      .set("Authorization", `Bearer ${tokenA}`);
    expect(repeated.body.created).toBe(0);
    expect(repeated.body.skipped).toBe(2);

    await request(app.getHttpServer())
      .put(`/v1/meal-plans/${WEEK}`)
      .set("Authorization", `Bearer ${tokenA}`)
      .send({
        days: ["2026-12-07", "2026-12-08", "2026-12-09", "2026-12-10", "2026-12-11", "2026-12-12", "2026-12-13"].map(
          (date) => ({
            date,
            slots:
              date === WEEK
                ? [
                    {
                      date,
                      meal: "Оройн хоол",
                      time: "18:00",
                      recipeId: "statealpha",
                    },
                  ]
                : [],
          }),
        ),
      });
    const replaced = await request(app.getHttpServer())
      .post(`/v1/meal-plans/${WEEK}/grocery-items`)
      .query({ mode: "replace" })
      .set("Authorization", `Bearer ${tokenA}`);
    expect(replaced.body.created).toBe(0);
    expect(replaced.body.skipped).toBe(0);
    expect(
      replaced.body.items.map((item: { ingredientName: string }) => item.ingredientName),
    ).toEqual(["гурил"]);
    expect(replaced.body.items[0].amount).toBe("100 г");

    const rows = await request(app.getHttpServer())
      .get("/v1/grocery-items")
      .set("Authorization", `Bearer ${tokenA}`);
    expect(rows.body.some((item: { id: string }) => item.id === manualId)).toBe(
      true,
    );

    const missingMode = await request(app.getHttpServer())
      .post(`/v1/meal-plans/${WEEK}/grocery-items`)
      .set("Authorization", `Bearer ${tokenA}`);
    expect(missingMode.status).toBe(400);
    expect(missingMode.body.error.code).toBe("validation_error");

    await request(app.getHttpServer())
      .patch(`/v1/grocery-items/${manualId}`)
      .set("Authorization", `Bearer ${tokenA}`)
      .send({ checked: true });
    const cleared = await request(app.getHttpServer())
      .delete("/v1/grocery-items")
      .query({ checked: true })
      .set("Authorization", `Bearer ${tokenA}`);
    expect(cleared.status).toBe(204);
    const after = await request(app.getHttpServer())
      .get("/v1/grocery-items")
      .query({ checked: true })
      .set("Authorization", `Bearer ${tokenA}`);
    expect(after.body).toEqual([]);
  });

  it("validates pantry categories and keeps items private", async () => {
    const bad = await request(app.getHttpServer())
      .post("/v1/pantry-items")
      .set("Authorization", `Bearer ${tokenA}`)
      .send({
        name: "Гурил",
        label: "Гурил",
        amount: 1,
        unit: "кг",
        category: "Бусад",
        place: "Шүүгээ",
      });
    expect(bad.status).toBe(400);
    expect(bad.body.error.code).toBe("validation_error");

    const created = await request(app.getHttpServer())
      .post("/v1/pantry-items")
      .set("Authorization", `Bearer ${tokenA}`)
      .send({
        name: "  Гурил   Цагаан ",
        label: "Гурил",
        amount: 1.5,
        unit: "кг",
        category: "Үр тариа",
        place: "Шүүгээ",
        expiresAt: "2026-12-20",
      });
    expect(created.status).toBe(201);
    expect(created.body.name).toBe("гурил цагаан");
    expect(created.body.category).toBe("Үр тариа");
    expect(created.body.expiresAt).toBe("2026-12-20");

    const hidden = await request(app.getHttpServer())
      .delete(`/v1/pantry-items/${created.body.id}`)
      .set("Authorization", `Bearer ${tokenB}`);
    expect(hidden.status).toBe(404);

    const removed = await request(app.getHttpServer())
      .delete(`/v1/pantry-items/${created.body.id}`)
      .set("Authorization", `Bearer ${tokenA}`);
    expect(removed.status).toBe(204);
  });

  it("returns default preferences until the user saves them", async () => {
    const fresh = await request(app.getHttpServer())
      .get("/v1/preferences")
      .set("Authorization", `Bearer ${tokenB}`);
    expect(fresh.body).toEqual({
      cuisines: [],
      diets: [],
      avoid: [],
      cookTime: null,
      servings: 2,
    });

    const saved = await request(app.getHttpServer())
      .put("/v1/preferences")
      .set("Authorization", `Bearer ${tokenA}`)
      .send({
        cuisines: ["Монгол уламжлалт"],
        diets: [],
        avoid: ["сонгино"],
        cookTime: "15–20 мин",
        servings: 4,
      });
    expect(saved.status).toBe(200);
    expect(saved.body.servings).toBe(4);
    expect(saved.body.cookTime).toBe("15–20 мин");

    const isolated = await request(app.getHttpServer())
      .get("/v1/preferences")
      .set("Authorization", `Bearer ${tokenB}`);
    expect(isolated.body.servings).toBe(2);
  });
});

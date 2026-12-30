import { Injectable } from "@nestjs/common";
import { Prisma } from "../generated/prisma/client";
import { apiException } from "../common/api-error";
import { assertUuid, formatIsoDate, parseWeekStart } from "../common/dates";
import { PrismaService } from "../prisma/prisma.service";
import type {
  GroceryItemPatchDto,
  GroceryItemWriteDto,
  GroceryListQuery,
} from "./grocery.dto";

type GroceryBody = {
  id: string;
  name: string;
  note: string;
  amount: string;
  checked: boolean;
  group: string;
  ingredientName: string | null;
  recipeId: string | null;
  unit: string | null;
  origin: "manual" | "meal-plan";
  planWeek: string | null;
};

type Collapsed = {
  ingredientName: string;
  unit: string;
  amount: string;
  name: string;
  note: string;
  recipeId: string;
};

type Tx = Prisma.TransactionClient;

@Injectable()
export class GroceryService {
  constructor(private readonly prisma: PrismaService) {}

  async list(userId: string, query: GroceryListQuery): Promise<GroceryBody[]> {
    const rows = await this.prisma.groceryItem.findMany({
      where: {
        userId,
        ...(query.checked === undefined ? {} : { checked: query.checked }),
        ...(query.group === undefined ? {} : { group: query.group }),
      },
      orderBy: [{ group: "asc" }, { createdAt: "asc" }],
    });
    return rows.map((row) => this.present(row));
  }

  async create(userId: string, body: GroceryItemWriteDto): Promise<GroceryBody> {
    if (body.recipeId) {
      await this.requireRecipe(body.recipeId);
    }
    try {
      const row = await this.prisma.groceryItem.create({
        data: {
          userId,
          name: body.name,
          note: body.note ?? "",
          amount: body.amount,
          checked: body.checked ?? false,
          group: body.group,
          ingredientName: body.ingredientName ?? null,
          unit: body.unit ?? null,
          recipeId: body.recipeId ?? null,
          origin: "manual",
          planWeek: null,
        },
      });
      return this.present(row);
    } catch (error) {
      this.rethrowConflict(error);
    }
  }

  async deleteChecked(userId: string, checked: boolean): Promise<void> {
    await this.prisma.groceryItem.deleteMany({ where: { userId, checked } });
  }

  async update(
    userId: string,
    itemId: string,
    body: GroceryItemPatchDto,
  ): Promise<GroceryBody> {
    assertUuid(itemId, "itemId");
    if (
      body.name === undefined &&
      body.note === undefined &&
      body.amount === undefined &&
      body.checked === undefined &&
      body.group === undefined &&
      body.ingredientName === undefined &&
      body.recipeId === undefined &&
      body.unit === undefined
    ) {
      throw apiException(400, "validation_error", "Request validation failed.", [
        { message: "At least one field is required." },
      ]);
    }
    if (body.recipeId) {
      await this.requireRecipe(body.recipeId);
    }
    const existing = await this.owned(userId, itemId);
    try {
      const row = await this.prisma.groceryItem.update({
        where: { id: existing.id },
        data: {
          ...(body.name !== undefined ? { name: body.name } : {}),
          ...(body.note !== undefined ? { note: body.note } : {}),
          ...(body.amount !== undefined ? { amount: body.amount } : {}),
          ...(body.checked !== undefined ? { checked: body.checked } : {}),
          ...(body.group !== undefined ? { group: body.group } : {}),
          ...(body.ingredientName !== undefined
            ? { ingredientName: body.ingredientName }
            : {}),
          ...(body.recipeId !== undefined ? { recipeId: body.recipeId } : {}),
          ...(body.unit !== undefined ? { unit: body.unit } : {}),
        },
      });
      return this.present(row);
    } catch (error) {
      this.rethrowConflict(error);
    }
  }

  async remove(userId: string, itemId: string): Promise<void> {
    assertUuid(itemId, "itemId");
    const existing = await this.owned(userId, itemId);
    await this.prisma.groceryItem.delete({ where: { id: existing.id } });
  }

  async importWeek(
    userId: string,
    weekStartRaw: string,
    mode: "merge" | "replace",
  ): Promise<{
    mode: "merge" | "replace";
    created: number;
    skipped: number;
    items: GroceryBody[];
  }> {
    const weekStart = parseWeekStart(weekStartRaw);
    const collapsed = await this.collapse(userId, weekStart);
    const result = await this.prisma.$transaction(async (tx) => {
      await this.lockPlan(tx, userId, weekStart);
      let created = 0;
      let skipped = 0;
      if (mode === "replace") {
        const current = await tx.groceryItem.findMany({
          where: { userId, origin: "meal-plan", planWeek: weekStart },
        });
        const keep = new Set<string>();
        const missing: Collapsed[] = [];
        for (const item of collapsed) {
          const row = current.find(
            (candidate) =>
              candidate.ingredientName === item.ingredientName &&
              candidate.unit === item.unit,
          );
          if (row) {
            await tx.groceryItem.update({
              where: { id: row.id },
              data: {
                name: item.name,
                note: item.note,
                amount: item.amount,
                recipeId: item.recipeId,
              },
            });
            keep.add(row.id);
          } else {
            missing.push(item);
          }
        }
        created = await this.insertMealPlanRows(
          tx,
          userId,
          weekStart,
          missing,
        );
        const stale = current.filter((row) => !keep.has(row.id));
        if (stale.length > 0) {
          await tx.groceryItem.deleteMany({
            where: { id: { in: stale.map((row) => row.id) } },
          });
        }
      } else {
        const current = await tx.groceryItem.findMany({
          where: { userId, origin: "meal-plan", planWeek: weekStart },
        });
        const have = new Set(
          current.map(
            (row) => `${row.ingredientName ?? ""}\u0000${row.unit ?? ""}`,
          ),
        );
        const missing = collapsed.filter(
          (item) => !have.has(`${item.ingredientName}\u0000${item.unit}`),
        );
        skipped = collapsed.length - missing.length;
        created = await this.insertMealPlanRows(
          tx,
          userId,
          weekStart,
          missing,
        );
        skipped += missing.length - created;
      }
      const items = await tx.groceryItem.findMany({
        where: { userId, origin: "meal-plan", planWeek: weekStart },
        orderBy: [{ group: "asc" }, { createdAt: "asc" }],
      });
      return { created, skipped, items };
    });
    return {
      mode,
      created: result.created,
      skipped: result.skipped,
      items: result.items.map((row) => this.present(row)),
    };
  }

  private async insertMealPlanRows(
    tx: Tx,
    userId: string,
    weekStart: Date,
    items: Collapsed[],
  ): Promise<number> {
    if (items.length === 0) {
      return 0;
    }
    const inserted = await tx.groceryItem.createMany({
      data: items.map((item) => ({
        userId,
        name: item.name,
        note: item.note,
        amount: item.amount,
        checked: false,
        group: "Жороос",
        ingredientName: item.ingredientName,
        unit: item.unit,
        origin: "meal-plan",
        planWeek: weekStart,
        recipeId: item.recipeId,
      })),
      skipDuplicates: true,
    });
    return inserted.count;
  }

  private async lockPlan(
    tx: Tx,
    userId: string,
    weekStart: Date,
  ): Promise<void> {
    await tx.$queryRaw`SELECT "id" FROM "MealPlan" WHERE "userId" = CAST(${userId} AS uuid) AND "weekStart" = CAST(${formatIsoDate(weekStart)} AS date) FOR UPDATE`;
  }

  private async collapse(userId: string, weekStart: Date): Promise<Collapsed[]> {
    const plan = await this.prisma.mealPlan.findUnique({
      where: { userId_weekStart: { userId, weekStart } },
      include: {
        slots: {
          orderBy: [{ date: "asc" }, { time: "asc" }],
          include: {
            recipe: {
              include: { ingredients: { orderBy: { position: "asc" } } },
            },
          },
        },
      },
    });
    if (!plan) {
      return [];
    }
    if (plan.slots.some((slot) => slot.recipe === null)) {
      throw apiException(404, "recipe_not_found", "Recipe was not found.");
    }
    const groups = new Map<
      string,
      Collapsed & { total: number }
    >();
    for (const slot of plan.slots) {
      for (const ingredient of slot.recipe.ingredients) {
        const key = `${ingredient.name}\u0000${ingredient.unit}`;
        const amount = Number(ingredient.amount.toString());
        const existing = groups.get(key);
        if (!existing) {
          groups.set(key, {
            ingredientName: ingredient.name,
            unit: ingredient.unit,
            total: amount,
            amount: "",
            name: ingredient.label || ingredient.name,
            note: ingredient.note,
            recipeId: slot.recipeId,
          });
        } else {
          existing.total += amount;
        }
      }
    }
    return [...groups.values()].map((item) => ({
      ingredientName: item.ingredientName,
      unit: item.unit,
      amount: `${formatQuantity(item.total)} ${item.unit}`,
      name: item.name,
      note: item.note,
      recipeId: item.recipeId,
    }));
  }

  private async owned(userId: string, itemId: string) {
    const row = await this.prisma.groceryItem.findFirst({
      where: { id: itemId, userId },
    });
    if (!row) {
      throw apiException(404, "not_found", "Grocery item was not found.");
    }
    return row;
  }

  private async requireRecipe(recipeId: string): Promise<void> {
    const recipe = await this.prisma.recipe.findUnique({
      where: { id: recipeId },
      select: { id: true },
    });
    if (!recipe) {
      throw apiException(404, "recipe_not_found", "Recipe was not found.");
    }
  }

  private rethrowConflict(error: unknown): never {
    if (
      error instanceof Prisma.PrismaClientKnownRequestError &&
      error.code === "P2002"
    ) {
      throw apiException(
        409,
        "conflict",
        "The request conflicts with stored state.",
      );
    }
    throw error;
  }

  private present(row: {
    id: string;
    name: string;
    note: string;
    amount: string;
    checked: boolean;
    group: string;
    ingredientName: string | null;
    recipeId: string | null;
    unit: string | null;
    origin: string;
    planWeek: Date | null;
  }): GroceryBody {
    return {
      id: row.id,
      name: row.name,
      note: row.note,
      amount: row.amount,
      checked: row.checked,
      group: row.group,
      ingredientName: row.ingredientName,
      recipeId: row.recipeId,
      unit: row.unit,
      origin: row.origin === "meal-plan" ? "meal-plan" : "manual",
      planWeek: row.planWeek ? formatIsoDate(row.planWeek) : null,
    };
  }
}

function formatQuantity(value: number): string {
  const rounded = Math.round(value * 1000) / 1000;
  return rounded.toString();
}

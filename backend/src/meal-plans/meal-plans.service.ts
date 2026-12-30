import { Injectable } from "@nestjs/common";
import { Prisma } from "../generated/prisma/client";
import { apiException } from "../common/api-error";
import {
  addUtcDays,
  formatIsoDate,
  parseIsoDate,
  parseWeekStart,
  weekDates,
} from "../common/dates";
import { PrismaService } from "../prisma/prisma.service";
import type {
  MealPlanWriteDto,
  MealSlotPatchDto,
  MealSlotWriteDto,
} from "./meal-plans.dto";

type SlotBody = {
  id: string;
  date: string;
  meal: string;
  time: string;
  recipeId: string;
  note: string | null;
};

type PlanBody = {
  weekStart: string;
  days: Array<{ date: string; slots: SlotBody[] }>;
};

type Tx = Prisma.TransactionClient;

@Injectable()
export class MealPlansService {
  constructor(private readonly prisma: PrismaService) {}

  async get(userId: string, weekStartRaw: string): Promise<PlanBody> {
    const weekStart = parseWeekStart(weekStartRaw);
    const plan = await this.prisma.mealPlan.findUnique({
      where: { userId_weekStart: { userId, weekStart } },
      include: { slots: { orderBy: [{ date: "asc" }, { time: "asc" }] } },
    });
    return this.present(weekStart, plan?.slots ?? []);
  }

  async replace(
    userId: string,
    weekStartRaw: string,
    body: MealPlanWriteDto,
  ): Promise<PlanBody> {
    const weekStart = parseWeekStart(weekStartRaw);
    const expected = weekDates(weekStart);
    const dates = body.days.map((day) => day.date);
    if (dates.join(",") !== expected.join(",")) {
      throw apiException(400, "validation_error", "Request validation failed.", [
        {
          field: "days",
          message: "Days must be the Monday through Sunday of this week, in order.",
        },
      ]);
    }
    const recipeIds = body.days.flatMap((day) =>
      day.slots.map((slot) => slot.recipeId),
    );
    await this.requireRecipes(recipeIds);
    for (const day of body.days) {
      for (const slot of day.slots) {
        if (slot.date !== day.date) {
          throw apiException(400, "validation_error", "Request validation failed.", [
            { field: "date", message: "Slot date must match its day." },
          ]);
        }
      }
    }
    const plan = await this.prisma.$transaction(async (tx) => {
      const stored = await this.ensurePlanLocked(tx, userId, weekStart);
      await tx.mealSlot.deleteMany({ where: { mealPlanId: stored.id } });
      if (recipeIds.length > 0) {
        await tx.mealSlot.createMany({
          data: body.days.flatMap((day) =>
            day.slots.map((slot) => ({
              mealPlanId: stored.id,
              date: parseIsoDate(slot.date, "date"),
              meal: slot.meal,
              time: slot.time,
              recipeId: slot.recipeId,
              note: slot.note ?? null,
            })),
          ),
        });
      }
      return tx.mealPlan.findUniqueOrThrow({
        where: { id: stored.id },
        include: { slots: { orderBy: [{ date: "asc" }, { time: "asc" }] } },
      });
    });
    return this.present(weekStart, plan.slots);
  }

  async addSlot(
    userId: string,
    weekStartRaw: string,
    body: MealSlotWriteDto,
  ): Promise<SlotBody> {
    const weekStart = parseWeekStart(weekStartRaw);
    this.assertInWeek(weekStart, body.date);
    await this.requireRecipes([body.recipeId]);
    const date = parseIsoDate(body.date, "date");
    const slot = await this.prisma.$transaction(async (tx) => {
      const plan = await this.ensurePlanLocked(tx, userId, weekStart);
      const count = await tx.mealSlot.count({
        where: { mealPlanId: plan.id, date },
      });
      if (count >= 8) {
        throw apiException(400, "validation_error", "Request validation failed.", [
          { field: "date", message: "A day can have at most 8 slots." },
        ]);
      }
      return tx.mealSlot.create({
        data: {
          mealPlanId: plan.id,
          date,
          meal: body.meal,
          time: body.time,
          recipeId: body.recipeId,
          note: body.note ?? null,
        },
      });
    });
    return this.presentSlot(slot);
  }

  async updateSlot(
    userId: string,
    weekStartRaw: string,
    slotId: string,
    body: MealSlotPatchDto,
  ): Promise<SlotBody> {
    if (
      body.date === undefined &&
      body.meal === undefined &&
      body.time === undefined &&
      body.recipeId === undefined &&
      body.note === undefined
    ) {
      throw apiException(400, "validation_error", "Request validation failed.", [
        { message: "At least one field is required." },
      ]);
    }
    const weekStart = parseWeekStart(weekStartRaw);
    const slot = await this.findOwnedSlot(userId, weekStart, slotId);
    if (body.date !== undefined) {
      this.assertInWeek(weekStart, body.date);
    }
    if (body.recipeId !== undefined) {
      await this.requireRecipes([body.recipeId]);
    }
    const nextDate =
      body.date === undefined ? slot.date : parseIsoDate(body.date, "date");
    const updated = await this.prisma.$transaction(async (tx) => {
      await this.lockPlan(tx, slot.mealPlanId);
      const count = await tx.mealSlot.count({
        where: {
          mealPlanId: slot.mealPlanId,
          date: nextDate,
          NOT: { id: slot.id },
        },
      });
      if (count >= 8) {
        throw apiException(400, "validation_error", "Request validation failed.", [
          { field: "date", message: "A day can have at most 8 slots." },
        ]);
      }
      return tx.mealSlot.update({
        where: { id: slot.id },
        data: {
          ...(body.date !== undefined ? { date: nextDate } : {}),
          ...(body.meal !== undefined ? { meal: body.meal } : {}),
          ...(body.time !== undefined ? { time: body.time } : {}),
          ...(body.recipeId !== undefined ? { recipeId: body.recipeId } : {}),
          ...(body.note !== undefined ? { note: body.note } : {}),
        },
      });
    });
    return this.presentSlot(updated);
  }

  async deleteSlot(
    userId: string,
    weekStartRaw: string,
    slotId: string,
  ): Promise<void> {
    const weekStart = parseWeekStart(weekStartRaw);
    const slot = await this.findOwnedSlot(userId, weekStart, slotId);
    await this.prisma.mealSlot.delete({ where: { id: slot.id } });
  }

  private async ensurePlanLocked(tx: Tx, userId: string, weekStart: Date) {
    await tx.mealPlan.createMany({
      data: [{ userId, weekStart }],
      skipDuplicates: true,
    });
    const plan = await tx.mealPlan.findUniqueOrThrow({
      where: { userId_weekStart: { userId, weekStart } },
    });
    await this.lockPlan(tx, plan.id);
    return plan;
  }

  private async lockPlan(tx: Tx, planId: string): Promise<void> {
    await tx.$queryRaw`SELECT "id" FROM "MealPlan" WHERE "id" = CAST(${planId} AS uuid) FOR UPDATE`;
  }

  private async findOwnedSlot(
    userId: string,
    weekStart: Date,
    slotId: string,
  ) {
    const slot = await this.prisma.mealSlot.findFirst({
      where: {
        id: slotId,
        mealPlan: { userId, weekStart },
      },
    });
    if (!slot) {
      throw apiException(404, "not_found", "Meal slot was not found.");
    }
    return slot;
  }

  private assertInWeek(weekStart: Date, date: string): void {
    const parsed = parseIsoDate(date, "date");
    const end = addUtcDays(weekStart, 6);
    if (parsed < weekStart || parsed > end) {
      throw apiException(400, "validation_error", "Request validation failed.", [
        { field: "date", message: "Date must fall inside the week." },
      ]);
    }
  }

  private async requireRecipes(recipeIds: string[]): Promise<void> {
    const unique = [...new Set(recipeIds)];
    if (unique.length === 0) {
      return;
    }
    const found = await this.prisma.recipe.count({
      where: { id: { in: unique } },
    });
    if (found !== unique.length) {
      throw apiException(404, "recipe_not_found", "Recipe was not found.");
    }
  }

  private present(
    weekStart: Date,
    slots: Array<{
      id: string;
      date: Date;
      meal: string;
      time: string;
      recipeId: string;
      note: string | null;
    }>,
  ): PlanBody {
    const dates = weekDates(weekStart);
    return {
      weekStart: formatIsoDate(weekStart),
      days: dates.map((date) => ({
        date,
        slots: slots
          .filter((slot) => formatIsoDate(slot.date) === date)
          .map((slot) => this.presentSlot(slot)),
      })),
    };
  }

  private presentSlot(slot: {
    id: string;
    date: Date;
    meal: string;
    time: string;
    recipeId: string;
    note: string | null;
  }): SlotBody {
    return {
      id: slot.id,
      date: formatIsoDate(slot.date),
      meal: slot.meal,
      time: slot.time,
      recipeId: slot.recipeId,
      note: slot.note,
    };
  }
}

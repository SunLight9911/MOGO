import { Injectable } from "@nestjs/common";
import { PantryCategory, Prisma } from "../generated/prisma/client";
import { apiException } from "../common/api-error";
import { assertUuid, formatIsoDate, parseIsoDate } from "../common/dates";
import { PrismaService } from "../prisma/prisma.service";
import { PANTRY_CATEGORIES, type PantryCategoryLabel } from "./pantry-category";
import type { PantryItemPatchDto, PantryItemWriteDto } from "./pantry.dto";

const TO_PRISMA: Record<PantryCategoryLabel, PantryCategory> = {
  "Мах, уураг": PantryCategory.meat_protein,
  "Ногоо, жимс": PantryCategory.produce,
  "Сүү, өндөг": PantryCategory.dairy_eggs,
  "Үр тариа": PantryCategory.grains,
};

const FROM_PRISMA: Record<PantryCategory, PantryCategoryLabel> = {
  [PantryCategory.meat_protein]: "Мах, уураг",
  [PantryCategory.produce]: "Ногоо, жимс",
  [PantryCategory.dairy_eggs]: "Сүү, өндөг",
  [PantryCategory.grains]: "Үр тариа",
};

type PantryBody = {
  id: string;
  name: string;
  label: string;
  amount: number;
  unit: string;
  note: string;
  category: PantryCategoryLabel;
  place: string;
  expiresAt: string | null;
};

@Injectable()
export class PantryService {
  constructor(private readonly prisma: PrismaService) {}

  async list(userId: string): Promise<PantryBody[]> {
    const rows = await this.prisma.pantryItem.findMany({
      where: { userId },
      orderBy: [{ expiresAt: { sort: "asc", nulls: "last" } }, { name: "asc" }],
    });
    return rows.map((row) => this.present(row));
  }

  async create(userId: string, body: PantryItemWriteDto): Promise<PantryBody> {
    const name = requireCanonicalName(body.name);
    const row = await this.prisma.pantryItem.create({
      data: {
        userId,
        name,
        label: body.label,
        amount: body.amount,
        unit: body.unit,
        note: body.note ?? "",
        category: TO_PRISMA[body.category],
        place: body.place,
        expiresAt:
          body.expiresAt == null ? null : parseIsoDate(body.expiresAt, "expiresAt"),
      },
    });
    return this.present(row);
  }

  async update(
    userId: string,
    itemId: string,
    body: PantryItemPatchDto,
  ): Promise<PantryBody> {
    assertUuid(itemId, "itemId");
    if (
      body.name === undefined &&
      body.label === undefined &&
      body.amount === undefined &&
      body.unit === undefined &&
      body.note === undefined &&
      body.category === undefined &&
      body.place === undefined &&
      body.expiresAt === undefined
    ) {
      throw apiException(400, "validation_error", "Request validation failed.", [
        { message: "At least one field is required." },
      ]);
    }
    await this.owned(userId, itemId);
    const row = await this.prisma.pantryItem.update({
      where: { id: itemId },
      data: {
        ...(body.name !== undefined ? { name: requireCanonicalName(body.name) } : {}),
        ...(body.label !== undefined ? { label: body.label } : {}),
        ...(body.amount !== undefined ? { amount: body.amount } : {}),
        ...(body.unit !== undefined ? { unit: body.unit } : {}),
        ...(body.note !== undefined ? { note: body.note } : {}),
        ...(body.category !== undefined
          ? { category: TO_PRISMA[body.category] }
          : {}),
        ...(body.place !== undefined ? { place: body.place } : {}),
        ...(body.expiresAt !== undefined
          ? {
              expiresAt:
                body.expiresAt === null
                  ? null
                  : parseIsoDate(body.expiresAt, "expiresAt"),
            }
          : {}),
      },
    });
    return this.present(row);
  }

  async remove(userId: string, itemId: string): Promise<void> {
    assertUuid(itemId, "itemId");
    await this.owned(userId, itemId);
    await this.prisma.pantryItem.delete({ where: { id: itemId } });
  }

  private async owned(userId: string, itemId: string): Promise<void> {
    const row = await this.prisma.pantryItem.findFirst({
      where: { id: itemId, userId },
      select: { id: true },
    });
    if (!row) {
      throw apiException(404, "not_found", "Pantry item was not found.");
    }
  }

  private present(row: {
    id: string;
    name: string;
    label: string;
    amount: Prisma.Decimal;
    unit: string;
    note: string;
    category: PantryCategory;
    place: string;
    expiresAt: Date | null;
  }): PantryBody {
    const category = FROM_PRISMA[row.category];
    if (!PANTRY_CATEGORIES.includes(category)) {
      throw apiException(400, "validation_error", "Request validation failed.", [
        { field: "category", message: "Unknown pantry category." },
      ]);
    }
    return {
      id: row.id,
      name: row.name,
      label: row.label,
      amount: Number(row.amount.toString()),
      unit: row.unit,
      note: row.note,
      category,
      place: row.place,
      expiresAt: row.expiresAt ? formatIsoDate(row.expiresAt) : null,
    };
  }
}

function canonicalName(value: string): string {
  return value.trim().toLowerCase().replace(/\s+/g, " ");
}

function requireCanonicalName(value: string): string {
  const name = canonicalName(value);
  if (name.length === 0) {
    throw apiException(400, "validation_error", "Request validation failed.", [
      { field: "name", message: "Name must not be empty." },
    ]);
  }
  return name;
}

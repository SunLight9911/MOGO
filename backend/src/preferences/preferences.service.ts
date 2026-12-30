import { Injectable } from "@nestjs/common";
import { PrismaService } from "../prisma/prisma.service";
import type { PreferencesDto } from "./preferences.dto";

type PreferencesBody = {
  cuisines: string[];
  diets: string[];
  avoid: string[];
  cookTime: string | null;
  servings: number;
};

const EMPTY: PreferencesBody = {
  cuisines: [],
  diets: [],
  avoid: [],
  cookTime: null,
  servings: 2,
};

@Injectable()
export class PreferencesService {
  constructor(private readonly prisma: PrismaService) {}

  async get(userId: string): Promise<PreferencesBody> {
    const row = await this.prisma.preferences.findUnique({ where: { userId } });
    if (!row) {
      return EMPTY;
    }
    return {
      cuisines: row.cuisines,
      diets: row.diets,
      avoid: row.avoid,
      cookTime: row.cookTime,
      servings: row.servings,
    };
  }

  async replace(userId: string, body: PreferencesDto): Promise<PreferencesBody> {
    const data = {
      cuisines: body.cuisines,
      diets: body.diets,
      avoid: body.avoid,
      cookTime: body.cookTime ?? null,
      servings: body.servings,
    };
    const row = await this.prisma.preferences.upsert({
      where: { userId },
      create: { userId, ...data },
      update: data,
    });
    return {
      cuisines: row.cuisines,
      diets: row.diets,
      avoid: row.avoid,
      cookTime: row.cookTime,
      servings: row.servings,
    };
  }
}

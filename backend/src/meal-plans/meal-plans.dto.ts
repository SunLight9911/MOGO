import { Type } from "class-transformer";
import {
  ArrayMaxSize,
  ArrayMinSize,
  IsIn,
  IsOptional,
  IsString,
  Matches,
  MaxLength,
  MinLength,
  ValidateNested,
} from "class-validator";

const SLOT_MEALS = [
  "Өглөөний цай",
  "Өдрийн хоол",
  "Оройн хоол",
  "Амттан",
  "Зууш",
] as const;

const CLOCK = /^([01][0-9]|2[0-3]):[0-5][0-9]$/;
const RECIPE_ID = /^[a-z][a-z0-9]*$/;

export class MealSlotWriteDto {
  @IsString()
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  date!: string;

  @IsIn(SLOT_MEALS)
  meal!: (typeof SLOT_MEALS)[number];

  @Matches(CLOCK)
  time!: string;

  @IsString()
  @MinLength(1)
  @MaxLength(64)
  @Matches(RECIPE_ID)
  recipeId!: string;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  note?: string | null;
}

export class MealPlanDayWriteDto {
  @IsString()
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  date!: string;

  @ArrayMaxSize(8)
  @ValidateNested({ each: true })
  @Type(() => MealSlotWriteDto)
  slots!: MealSlotWriteDto[];
}

export class MealPlanWriteDto {
  @ArrayMinSize(7)
  @ArrayMaxSize(7)
  @ValidateNested({ each: true })
  @Type(() => MealPlanDayWriteDto)
  days!: MealPlanDayWriteDto[];
}

export class MealSlotPatchDto {
  @IsOptional()
  @IsString()
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  date?: string;

  @IsOptional()
  @IsIn(SLOT_MEALS)
  meal?: (typeof SLOT_MEALS)[number];

  @IsOptional()
  @Matches(CLOCK)
  time?: string;

  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(64)
  @Matches(RECIPE_ID)
  recipeId?: string;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  note?: string | null;
}

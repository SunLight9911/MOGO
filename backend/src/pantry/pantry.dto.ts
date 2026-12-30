import { Transform, Type } from "class-transformer";
import {
  IsIn,
  IsNumber,
  IsOptional,
  IsString,
  Matches,
  Max,
  MaxLength,
  Min,
  MinLength,
} from "class-validator";
import { PANTRY_CATEGORIES } from "./pantry-category";

function trimString({ value }: { value: unknown }): unknown {
  return typeof value === "string" ? value.trim() : value;
}

const UNITS = ["г", "кг", "мл", "л", "ш", "боодол"] as const;
const PLACES = ["Хөргөгч", "Хөлдөөгч", "Шүүгээ"] as const;

export class PantryItemWriteDto {
  @Transform(trimString)
  @IsString()
  @MinLength(1)
  @MaxLength(80)
  name!: string;

  @IsString()
  @MinLength(1)
  @MaxLength(120)
  label!: string;

  @Type(() => Number)
  @IsNumber()
  @Min(0)
  @Max(100000)
  amount!: number;

  @IsIn(UNITS)
  unit!: (typeof UNITS)[number];

  @IsOptional()
  @IsString()
  @MaxLength(200)
  note?: string;

  @IsIn(PANTRY_CATEGORIES)
  category!: (typeof PANTRY_CATEGORIES)[number];

  @IsIn(PLACES)
  place!: (typeof PLACES)[number];

  @IsOptional()
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  expiresAt?: string | null;
}

export class PantryItemPatchDto {
  @IsOptional()
  @Transform(trimString)
  @IsString()
  @MinLength(1)
  @MaxLength(80)
  name?: string;

  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(120)
  label?: string;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  @Max(100000)
  amount?: number;

  @IsOptional()
  @IsIn(UNITS)
  unit?: (typeof UNITS)[number];

  @IsOptional()
  @IsString()
  @MaxLength(200)
  note?: string;

  @IsOptional()
  @IsIn(PANTRY_CATEGORIES)
  category?: (typeof PANTRY_CATEGORIES)[number];

  @IsOptional()
  @IsIn(PLACES)
  place?: (typeof PLACES)[number];

  @IsOptional()
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  expiresAt?: string | null;
}

import { Transform, Type } from "class-transformer";
import {
  ArrayMaxSize,
  IsBoolean,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
  MinLength,
} from "class-validator";
import { RECIPE_TAGS } from "./recipe-tags";

function asArray(value: unknown): unknown {
  if (value === undefined || value === null || value === "") {
    return undefined;
  }
  return Array.isArray(value) ? value : [value];
}

function emptyToUndefined(value: unknown): unknown {
  if (typeof value !== "string") {
    return value;
  }
  const trimmed = value.trim();
  return trimmed.length === 0 ? undefined : trimmed;
}

export class ListRecipesQuery {
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  page?: number;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(50)
  limit?: number;

  @IsOptional()
  @Transform(({ value }) => emptyToUndefined(value))
  @IsString()
  @MaxLength(100)
  q?: string;

  @IsOptional()
  @Transform(({ value }) => asArray(value))
  @IsString({ each: true })
  @IsIn(RECIPE_TAGS, { each: true })
  @ArrayMaxSize(10)
  tags?: string[];

  @IsOptional()
  @Transform(({ value }) => asArray(value))
  @IsString({ each: true })
  @MinLength(1, { each: true })
  @MaxLength(80, { each: true })
  @ArrayMaxSize(40)
  ingredients?: string[];

  @IsOptional()
  @IsIn(["any", "all"])
  ingredientMatch?: "any" | "all";

  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(40)
  meal?: string;

  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(80)
  cuisine?: string;

  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(40)
  level?: string;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(0)
  @Max(1440)
  maxMinutes?: number;

  @IsOptional()
  @Transform(({ value }) => {
    if (value === "true" || value === true) {
      return true;
    }
    if (value === "false" || value === false) {
      return false;
    }
    return value;
  })
  @IsBoolean()
  favorite?: boolean;
}

import { Transform } from "class-transformer";
import {
  IsBoolean,
  IsIn,
  IsOptional,
  IsString,
  Matches,
  MaxLength,
  MinLength,
} from "class-validator";

const RECIPE_ID = /^[a-z][a-z0-9]*$/;

function asBoolean(value: unknown): unknown {
  if (value === "true" || value === true) {
    return true;
  }
  if (value === "false" || value === false) {
    return false;
  }
  return value;
}

export class GroceryListQuery {
  @IsOptional()
  @Transform(({ value }) => asBoolean(value))
  @IsBoolean()
  checked?: boolean;

  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(80)
  group?: string;
}

export class GroceryCheckedQuery {
  @Transform(({ value }) => asBoolean(value))
  @IsBoolean()
  checked!: boolean;
}

export class GroceryItemWriteDto {
  @IsString()
  @MinLength(1)
  @MaxLength(120)
  name!: string;

  @IsOptional()
  @IsString()
  @MaxLength(200)
  note?: string;

  @IsString()
  @MinLength(1)
  @MaxLength(40)
  amount!: string;

  @IsOptional()
  @IsBoolean()
  checked?: boolean;

  @IsString()
  @MinLength(1)
  @MaxLength(80)
  group!: string;

  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(80)
  ingredientName?: string | null;

  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(64)
  @Matches(RECIPE_ID)
  recipeId?: string | null;

  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(32)
  unit?: string | null;
}

export class GroceryItemPatchDto {
  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(120)
  name?: string;

  @IsOptional()
  @IsString()
  @MaxLength(200)
  note?: string;

  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(40)
  amount?: string;

  @IsOptional()
  @IsBoolean()
  checked?: boolean;

  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(80)
  group?: string;

  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(80)
  ingredientName?: string | null;

  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(64)
  @Matches(RECIPE_ID)
  recipeId?: string | null;

  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(32)
  unit?: string | null;
}

export class GroceryImportQuery {
  @IsIn(["merge", "replace"])
  mode!: "merge" | "replace";
}

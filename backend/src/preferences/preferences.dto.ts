import {
  ArrayMaxSize,
  ArrayUnique,
  IsArray,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
  MinLength,
} from "class-validator";

const COOK_TIMES = ["15–20 мин", "30–45 мин", "60+ мин"] as const;

export class PreferencesDto {
  @IsArray()
  @ArrayMaxSize(20)
  @ArrayUnique()
  @IsString({ each: true })
  @MinLength(1, { each: true })
  @MaxLength(80, { each: true })
  cuisines!: string[];

  @IsArray()
  @ArrayMaxSize(20)
  @ArrayUnique()
  @IsString({ each: true })
  @MinLength(1, { each: true })
  @MaxLength(80, { each: true })
  diets!: string[];

  @IsArray()
  @ArrayMaxSize(50)
  @ArrayUnique()
  @IsString({ each: true })
  @MinLength(1, { each: true })
  @MaxLength(80, { each: true })
  avoid!: string[];

  @IsOptional()
  @IsIn(COOK_TIMES)
  cookTime?: (typeof COOK_TIMES)[number] | null;

  @IsInt()
  @Min(1)
  @Max(10)
  servings!: number;
}

import { IsIn, IsOptional, IsString, MaxLength, MinLength } from "class-validator";

export class UpdateUserDto {
  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(80)
  displayName?: string | null;

  @IsOptional()
  @IsIn(["mn"])
  locale?: "mn";
}

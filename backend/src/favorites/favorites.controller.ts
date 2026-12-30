import {
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  Put,
  Query,
  Req,
  UseGuards,
} from "@nestjs/common";
import { AccessGuard, type RequestWithUser } from "../auth/access.guard";
import { apiException } from "../common/api-error";
import { PageQuery } from "./favorites.dto";
import { FavoritesService } from "./favorites.service";

function recipeIdOrThrow(recipeId: string): string {
  if (!/^[a-z][a-z0-9]*$/.test(recipeId) || recipeId.length > 64) {
    throw apiException(400, "validation_error", "Request validation failed.", [
      { field: "recipeId", message: "Must match the catalog id pattern." },
    ]);
  }
  return recipeId;
}

@Controller("v1/favorites")
@UseGuards(AccessGuard)
export class FavoritesController {
  constructor(private readonly favorites: FavoritesService) {}

  @Get()
  list(@Req() request: RequestWithUser, @Query() query: PageQuery) {
    return this.favorites.list(
      request.userId ?? "",
      query.page ?? 1,
      query.limit ?? 20,
    );
  }

  @Put(":recipeId")
  add(@Req() request: RequestWithUser, @Param("recipeId") recipeId: string) {
    return this.favorites.add(request.userId ?? "", recipeIdOrThrow(recipeId));
  }

  @Delete(":recipeId")
  @HttpCode(204)
  async remove(
    @Req() request: RequestWithUser,
    @Param("recipeId") recipeId: string,
  ): Promise<void> {
    await this.favorites.remove(request.userId ?? "", recipeIdOrThrow(recipeId));
  }
}

import {
  Controller,
  Get,
  Param,
  Query,
  Req,
  UseGuards,
} from "@nestjs/common";
import {
  OptionalAccessGuard,
  type RequestWithUser,
} from "../auth/access.guard";
import { ListRecipesQuery } from "./recipes.dto";
import { RecipesService } from "./recipes.service";

@Controller("v1/recipes")
@UseGuards(OptionalAccessGuard)
export class RecipesController {
  constructor(private readonly recipes: RecipesService) {}

  @Get()
  list(@Query() query: ListRecipesQuery, @Req() request: RequestWithUser) {
    return this.recipes.list(query, request.userId);
  }

  @Get(":recipeId")
  getOne(
    @Param("recipeId") recipeId: string,
    @Req() request: RequestWithUser,
  ) {
    return this.recipes.getOne(recipeId, request.userId);
  }
}

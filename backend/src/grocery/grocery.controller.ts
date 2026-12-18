import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  Patch,
  Post,
  Query,
  Req,
  UseGuards,
} from "@nestjs/common";
import { AccessGuard, type RequestWithUser } from "../auth/access.guard";
import {
  GroceryCheckedQuery,
  GroceryImportQuery,
  GroceryItemPatchDto,
  GroceryItemWriteDto,
  GroceryListQuery,
} from "./grocery.dto";
import { GroceryService } from "./grocery.service";

@Controller("v1/grocery-items")
@UseGuards(AccessGuard)
export class GroceryController {
  constructor(private readonly grocery: GroceryService) {}

  @Get()
  list(@Req() request: RequestWithUser, @Query() query: GroceryListQuery) {
    return this.grocery.list(request.userId ?? "", query);
  }

  @Post()
  @HttpCode(201)
  create(@Req() request: RequestWithUser, @Body() body: GroceryItemWriteDto) {
    return this.grocery.create(request.userId ?? "", body);
  }

  @Delete()
  @HttpCode(204)
  async deleteChecked(
    @Req() request: RequestWithUser,
    @Query() query: GroceryCheckedQuery,
  ): Promise<void> {
    await this.grocery.deleteChecked(request.userId ?? "", query.checked);
  }

  @Patch(":itemId")
  update(
    @Req() request: RequestWithUser,
    @Param("itemId") itemId: string,
    @Body() body: GroceryItemPatchDto,
  ) {
    return this.grocery.update(request.userId ?? "", itemId, body);
  }

  @Delete(":itemId")
  @HttpCode(204)
  async remove(
    @Req() request: RequestWithUser,
    @Param("itemId") itemId: string,
  ): Promise<void> {
    await this.grocery.remove(request.userId ?? "", itemId);
  }
}

@Controller("v1/meal-plans")
@UseGuards(AccessGuard)
export class GroceryImportController {
  constructor(private readonly grocery: GroceryService) {}

  @Post(":weekStart/grocery-items")
  @HttpCode(200)
  importWeek(
    @Req() request: RequestWithUser,
    @Param("weekStart") weekStart: string,
    @Query() query: GroceryImportQuery,
  ) {
    return this.grocery.importWeek(request.userId ?? "", weekStart, query.mode);
  }
}

import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  Patch,
  Post,
  Req,
  UseGuards,
} from "@nestjs/common";
import { AccessGuard, type RequestWithUser } from "../auth/access.guard";
import { PantryItemPatchDto, PantryItemWriteDto } from "./pantry.dto";
import { PantryService } from "./pantry.service";

@Controller("v1/pantry-items")
@UseGuards(AccessGuard)
export class PantryController {
  constructor(private readonly pantry: PantryService) {}

  @Get()
  list(@Req() request: RequestWithUser) {
    return this.pantry.list(request.userId ?? "");
  }

  @Post()
  @HttpCode(201)
  create(@Req() request: RequestWithUser, @Body() body: PantryItemWriteDto) {
    return this.pantry.create(request.userId ?? "", body);
  }

  @Patch(":itemId")
  update(
    @Req() request: RequestWithUser,
    @Param("itemId") itemId: string,
    @Body() body: PantryItemPatchDto,
  ) {
    return this.pantry.update(request.userId ?? "", itemId, body);
  }

  @Delete(":itemId")
  @HttpCode(204)
  async remove(
    @Req() request: RequestWithUser,
    @Param("itemId") itemId: string,
  ): Promise<void> {
    await this.pantry.remove(request.userId ?? "", itemId);
  }
}

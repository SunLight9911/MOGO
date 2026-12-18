import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  Patch,
  Post,
  Put,
  Req,
  UseGuards,
} from "@nestjs/common";
import { AccessGuard, type RequestWithUser } from "../auth/access.guard";
import { assertUuid } from "../common/dates";
import {
  MealPlanWriteDto,
  MealSlotPatchDto,
  MealSlotWriteDto,
} from "./meal-plans.dto";
import { MealPlansService } from "./meal-plans.service";

@Controller("v1/meal-plans")
@UseGuards(AccessGuard)
export class MealPlansController {
  constructor(private readonly plans: MealPlansService) {}

  @Get(":weekStart")
  get(@Req() request: RequestWithUser, @Param("weekStart") weekStart: string) {
    return this.plans.get(request.userId ?? "", weekStart);
  }

  @Put(":weekStart")
  replace(
    @Req() request: RequestWithUser,
    @Param("weekStart") weekStart: string,
    @Body() body: MealPlanWriteDto,
  ) {
    return this.plans.replace(request.userId ?? "", weekStart, body);
  }

  @Post(":weekStart/slots")
  @HttpCode(201)
  addSlot(
    @Req() request: RequestWithUser,
    @Param("weekStart") weekStart: string,
    @Body() body: MealSlotWriteDto,
  ) {
    return this.plans.addSlot(request.userId ?? "", weekStart, body);
  }

  @Patch(":weekStart/slots/:slotId")
  updateSlot(
    @Req() request: RequestWithUser,
    @Param("weekStart") weekStart: string,
    @Param("slotId") slotId: string,
    @Body() body: MealSlotPatchDto,
  ) {
    assertUuid(slotId, "slotId");
    return this.plans.updateSlot(request.userId ?? "", weekStart, slotId, body);
  }

  @Delete(":weekStart/slots/:slotId")
  @HttpCode(204)
  async deleteSlot(
    @Req() request: RequestWithUser,
    @Param("weekStart") weekStart: string,
    @Param("slotId") slotId: string,
  ): Promise<void> {
    assertUuid(slotId, "slotId");
    await this.plans.deleteSlot(request.userId ?? "", weekStart, slotId);
  }
}

import { Body, Controller, Get, Put, Req, UseGuards } from "@nestjs/common";
import { AccessGuard, type RequestWithUser } from "../auth/access.guard";
import { PreferencesDto } from "./preferences.dto";
import { PreferencesService } from "./preferences.service";

@Controller("v1/preferences")
@UseGuards(AccessGuard)
export class PreferencesController {
  constructor(private readonly preferences: PreferencesService) {}

  @Get()
  get(@Req() request: RequestWithUser) {
    return this.preferences.get(request.userId ?? "");
  }

  @Put()
  replace(@Req() request: RequestWithUser, @Body() body: PreferencesDto) {
    return this.preferences.replace(request.userId ?? "", body);
  }
}

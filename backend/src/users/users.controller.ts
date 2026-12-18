import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Patch,
  Req,
  UseGuards,
} from "@nestjs/common";
import { AccessGuard, type RequestWithUser } from "../auth/access.guard";
import { UpdateUserDto } from "./users.dto";
import { UsersService } from "./users.service";

@Controller("v1/users")
@UseGuards(AccessGuard)
export class UsersController {
  constructor(private readonly users: UsersService) {}

  @Get("me")
  getMe(@Req() request: RequestWithUser) {
    return this.users.getMe(request.userId ?? "");
  }

  @Patch("me")
  updateMe(@Req() request: RequestWithUser, @Body() body: UpdateUserDto) {
    return this.users.updateMe(request.userId ?? "", body);
  }

  @Delete("me")
  @HttpCode(204)
  async deleteMe(@Req() request: RequestWithUser): Promise<void> {
    await this.users.deleteMe(request.userId ?? "");
  }
}

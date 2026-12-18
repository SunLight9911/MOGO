import { Injectable } from "@nestjs/common";
import { Prisma } from "../generated/prisma/client";
import { apiException } from "../common/api-error";
import { PrismaService } from "../prisma/prisma.service";
import type { UpdateUserDto } from "./users.dto";
import { toUserBody, type UserBody } from "./user.presenter";

@Injectable()
export class UsersService {
  constructor(private readonly prisma: PrismaService) {}

  async getMe(userId: string): Promise<UserBody> {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user) {
      throw apiException(401, "unauthorized", "Authentication is required.");
    }
    return toUserBody(user);
  }

  async updateMe(userId: string, input: UpdateUserDto): Promise<UserBody> {
    if (input.displayName === undefined && input.locale === undefined) {
      throw apiException(400, "validation_error", "Request validation failed.", [
        { message: "At least one field is required." },
      ]);
    }
    try {
      const user = await this.prisma.user.update({
        where: { id: userId },
        data: {
          ...(input.displayName !== undefined
            ? { displayName: input.displayName }
            : {}),
          ...(input.locale !== undefined ? { locale: input.locale } : {}),
        },
      });
      return toUserBody(user);
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === "P2025"
      ) {
        throw apiException(401, "unauthorized", "Authentication is required.");
      }
      throw error;
    }
  }

  async deleteMe(userId: string): Promise<void> {
    const deleted = await this.prisma.user.deleteMany({ where: { id: userId } });
    if (deleted.count === 0) {
      throw apiException(401, "unauthorized", "Authentication is required.");
    }
  }
}

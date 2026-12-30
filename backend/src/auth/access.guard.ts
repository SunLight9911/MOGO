import {
  CanActivate,
  ExecutionContext,
  Injectable,
} from "@nestjs/common";
import { apiException } from "../common/api-error";
import { PrismaService } from "../prisma/prisma.service";
import { AuthTokens } from "./auth.tokens";

export type RequestWithUser = {
  headers: { authorization?: string };
  userId?: string;
};

@Injectable()
export class AccessGuard implements CanActivate {
  constructor(
    private readonly tokens: AuthTokens,
    private readonly prisma: PrismaService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context.switchToHttp().getRequest<RequestWithUser>();
    const userId = this.tokens.readAccessSubject(request.headers.authorization);
    await requireExistingUser(this.prisma, userId);
    request.userId = userId;
    return true;
  }
}

@Injectable()
export class OptionalAccessGuard implements CanActivate {
  constructor(
    private readonly tokens: AuthTokens,
    private readonly prisma: PrismaService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context.switchToHttp().getRequest<RequestWithUser>();
    if (!request.headers.authorization) {
      return true;
    }
    const userId = this.tokens.readAccessSubject(request.headers.authorization);
    await requireExistingUser(this.prisma, userId);
    request.userId = userId;
    return true;
  }
}

async function requireExistingUser(
  prisma: PrismaService,
  userId: string,
): Promise<void> {
  const user = await prisma.user.findUnique({
    where: { id: userId },
    select: { id: true },
  });
  if (!user) {
    throw apiException(401, "unauthorized", "Authentication is required.");
  }
}

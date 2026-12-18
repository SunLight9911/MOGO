import {
  CanActivate,
  ExecutionContext,
  Injectable,
} from "@nestjs/common";
import { AuthTokens } from "./auth.tokens";

export type RequestWithUser = {
  headers: { authorization?: string };
  userId?: string;
};

@Injectable()
export class AccessGuard implements CanActivate {
  constructor(private readonly tokens: AuthTokens) {}

  canActivate(context: ExecutionContext): boolean {
    const request = context.switchToHttp().getRequest<RequestWithUser>();
    request.userId = this.tokens.readAccessSubject(
      request.headers.authorization,
    );
    return true;
  }
}

@Injectable()
export class OptionalAccessGuard implements CanActivate {
  constructor(private readonly tokens: AuthTokens) {}

  canActivate(context: ExecutionContext): boolean {
    const request = context.switchToHttp().getRequest<RequestWithUser>();
    if (!request.headers.authorization) {
      return true;
    }
    request.userId = this.tokens.readAccessSubject(
      request.headers.authorization,
    );
    return true;
  }
}

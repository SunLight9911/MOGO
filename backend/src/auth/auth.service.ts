import { Injectable } from "@nestjs/common";
import { randomUUID } from "node:crypto";
import * as argon2 from "argon2";
import { Prisma } from "../generated/prisma/client";
import { apiException } from "../common/api-error";
import { PrismaService } from "../prisma/prisma.service";
import {
  accessTtlSeconds,
  AuthTokens,
  refreshTtlSeconds,
} from "./auth.tokens";
import type { LoginDto, RegisterDto } from "./auth.dto";
import { toUserBody, type UserBody } from "../users/user.presenter";

type TokenPairBody = {
  tokenType: "Bearer";
  accessToken: string;
  refreshToken: string;
  expiresIn: number;
  refreshExpiresIn: number;
};

export type AuthSessionBody = {
  tokens: TokenPairBody;
  user: UserBody;
};

@Injectable()
export class AuthService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly tokens: AuthTokens,
  ) {}

  async register(input: RegisterDto): Promise<AuthSessionBody> {
    const passwordHash = await argon2.hash(input.password, {
      type: argon2.argon2id,
    });
    try {
      const user = await this.prisma.user.create({
        data: {
          email: input.email,
          passwordHash,
          displayName: input.displayName ?? null,
        },
      });
      const tokens = await this.issueTokens(user.id);
      return { tokens, user: toUserBody(user) };
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === "P2002"
      ) {
        throw apiException(409, "email_taken", "Email is already registered.");
      }
      throw error;
    }
  }

  async login(input: LoginDto): Promise<AuthSessionBody> {
    const user = await this.prisma.user.findUnique({
      where: { email: input.email },
    });
    const matches =
      user !== null &&
      (await argon2.verify(user.passwordHash, input.password));
    if (!user || !matches) {
      throw apiException(
        401,
        "invalid_credentials",
        "Email or password is incorrect.",
      );
    }
    const tokens = await this.issueTokens(user.id);
    return { tokens, user: toUserBody(user) };
  }

  async refresh(refreshToken: string): Promise<TokenPairBody> {
    const claims = this.tokens.readRefresh(refreshToken);
    const stored = await this.prisma.refreshToken.findUnique({
      where: { jti: claims.jti },
    });
    if (!stored || stored.userId !== claims.userId) {
      throw apiException(401, "invalid_refresh", "Refresh token is invalid.");
    }
    if (stored.revokedAt) {
      await this.prisma.refreshToken.updateMany({
        where: { userId: stored.userId, revokedAt: null },
        data: { revokedAt: new Date() },
      });
      throw apiException(401, "invalid_refresh", "Refresh token is invalid.");
    }
    if (stored.expiresAt.getTime() <= Date.now()) {
      throw apiException(401, "invalid_refresh", "Refresh token is invalid.");
    }
    await this.prisma.refreshToken.update({
      where: { jti: stored.jti },
      data: { revokedAt: new Date() },
    });
    return this.issueTokens(stored.userId);
  }

  async logout(refreshToken: string): Promise<void> {
    let claims: { userId: string; jti: string };
    try {
      claims = this.tokens.readRefresh(refreshToken);
    } catch {
      return;
    }
    await this.prisma.refreshToken.updateMany({
      where: { jti: claims.jti, userId: claims.userId, revokedAt: null },
      data: { revokedAt: new Date() },
    });
  }

  private async issueTokens(userId: string): Promise<TokenPairBody> {
    const jti = randomUUID();
    const refresh = this.tokens.signRefresh(userId, jti);
    await this.prisma.refreshToken.create({
      data: {
        jti: refresh.jti,
        userId,
        expiresAt: new Date(Date.now() + refreshTtlSeconds() * 1000),
      },
    });
    return {
      tokenType: "Bearer",
      accessToken: this.tokens.signAccess(userId),
      refreshToken: refresh.token,
      expiresIn: accessTtlSeconds(),
      refreshExpiresIn: refreshTtlSeconds(),
    };
  }
}

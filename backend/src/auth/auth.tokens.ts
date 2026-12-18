import { Injectable, UnauthorizedException } from "@nestjs/common";
import { JwtService } from "@nestjs/jwt";
import { randomUUID } from "node:crypto";
import { apiException } from "../common/api-error";

export function accessTtlSeconds(): number {
  return readTtl("ACCESS_TOKEN_TTL_SECONDS", 900);
}

export function refreshTtlSeconds(): number {
  return readTtl("REFRESH_TOKEN_TTL_SECONDS", 2_592_000);
}

type AccessClaims = { sub: string; typ: "access" };
type RefreshClaims = { sub: string; typ: "refresh"; jti: string };

function readTtl(name: string, fallback: number): number {
  const raw = process.env[name];
  if (raw === undefined || raw === "") {
    return fallback;
  }
  const parsed = Number(raw);
  if (!Number.isInteger(parsed) || parsed < 1) {
    throw new Error(`${name} must be a positive integer`);
  }
  return parsed;
}

function readSecret(): string {
  const secret = process.env.JWT_SECRET;
  if (!secret) {
    throw new Error("JWT_SECRET is not set");
  }
  return secret;
}

@Injectable()
export class AuthTokens {
  constructor(private readonly jwt: JwtService) {}

  signAccess(userId: string): string {
    const claims: AccessClaims = { sub: userId, typ: "access" };
    return this.jwt.sign(claims, {
      expiresIn: accessTtlSeconds(),
      algorithm: "HS256",
    });
  }

  signRefresh(userId: string, jti = randomUUID()): { token: string; jti: string } {
    const claims: RefreshClaims = { sub: userId, typ: "refresh", jti };
    return {
      jti,
      token: this.jwt.sign(claims, {
        expiresIn: refreshTtlSeconds(),
        algorithm: "HS256",
      }),
    };
  }

  readAccessSubject(header: string | undefined): string {
    if (!header) {
      throw new UnauthorizedException();
    }
    const match = /^Bearer (.+)$/.exec(header);
    if (!match?.[1]) {
      throw new UnauthorizedException();
    }
    try {
      const payload = this.jwt.verify<AccessClaims>(match[1], {
        algorithms: ["HS256"],
      });
      if (payload.typ !== "access" || typeof payload.sub !== "string") {
        throw new UnauthorizedException();
      }
      return payload.sub;
    } catch (error) {
      if (error instanceof UnauthorizedException) {
        throw error;
      }
      throw new UnauthorizedException();
    }
  }

  readRefresh(token: string): { userId: string; jti: string } {
    try {
      const payload = this.jwt.verify<RefreshClaims>(token, {
        algorithms: ["HS256"],
      });
      if (
        payload.typ !== "refresh" ||
        typeof payload.sub !== "string" ||
        typeof payload.jti !== "string"
      ) {
        throw apiException(401, "invalid_refresh", "Refresh token is invalid.");
      }
      return { userId: payload.sub, jti: payload.jti };
    } catch (error) {
      if (
        typeof error === "object" &&
        error !== null &&
        "getStatus" in error
      ) {
        throw error;
      }
      throw apiException(401, "invalid_refresh", "Refresh token is invalid.");
    }
  }
}

export function jwtSecret(): string {
  return readSecret();
}

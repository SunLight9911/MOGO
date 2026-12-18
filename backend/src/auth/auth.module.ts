import { Module } from "@nestjs/common";
import { JwtModule } from "@nestjs/jwt";
import { AuthTokens, jwtSecret } from "./auth.tokens";
import { AuthService } from "./auth.service";
import { AuthController } from "./auth.controller";
import { AccessGuard, OptionalAccessGuard } from "./access.guard";

@Module({
  imports: [
    JwtModule.registerAsync({
      useFactory: () => ({
        secret: jwtSecret(),
        signOptions: { algorithm: "HS256" as const },
      }),
    }),
  ],
  controllers: [AuthController],
  providers: [AuthTokens, AuthService, AccessGuard, OptionalAccessGuard],
  exports: [AuthTokens, AccessGuard, OptionalAccessGuard],
})
export class AuthModule {}

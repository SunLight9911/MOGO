import { config } from "dotenv";
import { resolve } from "node:path";

config({ path: resolve(__dirname, "../.env") });

process.env.JWT_SECRET ??= "test-only-jwt-secret-not-for-production";
process.env.ACCESS_TOKEN_TTL_SECONDS ??= "900";
process.env.REFRESH_TOKEN_TTL_SECONDS ??= "2592000";

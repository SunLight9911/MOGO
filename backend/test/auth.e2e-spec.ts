import { INestApplication } from "@nestjs/common";
import request from "supertest";
import { createApp } from "./create-app";

describe("auth", () => {
  let app: INestApplication;
  const email = `phase1-${Date.now()}@example.com`;
  const password = "correct-horse";

  beforeAll(async () => {
    app = await createApp();
  });

  afterAll(async () => {
    await app?.close();
  });

  it("registers, logs in, rotates refresh tokens, and rejects reuse", async () => {
    const registered = await request(app.getHttpServer())
      .post("/v1/auth/register")
      .send({ email, password, displayName: "Номин" });
    expect(registered.status).toBe(201);
    expect(registered.body.tokens.tokenType).toBe("Bearer");
    expect(registered.body.tokens.expiresIn).toBe(900);
    expect(registered.body.tokens.refreshExpiresIn).toBe(2592000);
    expect(registered.body.user.email).toBe(email);
    expect(registered.body.user.displayName).toBe("Номин");
    expect(registered.body.user.locale).toBe("mn");
    expect(registered.body.user.premium).toEqual({
      active: false,
      plan: null,
      paidUntil: null,
    });

    const duplicate = await request(app.getHttpServer())
      .post("/v1/auth/register")
      .send({ email: email.toUpperCase(), password });
    expect(duplicate.status).toBe(409);
    expect(duplicate.body.error.code).toBe("email_taken");

    const badLogin = await request(app.getHttpServer())
      .post("/v1/auth/login")
      .send({ email, password: "wrong-password" });
    expect(badLogin.status).toBe(401);
    expect(badLogin.body.error.code).toBe("invalid_credentials");

    const unknown = await request(app.getHttpServer())
      .post("/v1/auth/login")
      .send({ email: "missing@example.com", password });
    expect(unknown.status).toBe(401);
    expect(unknown.body.error).toEqual(badLogin.body.error);

    const loggedIn = await request(app.getHttpServer())
      .post("/v1/auth/login")
      .send({ email, password });
    expect(loggedIn.status).toBe(200);
    const firstRefresh = loggedIn.body.tokens.refreshToken as string;

    const rotated = await request(app.getHttpServer())
      .post("/v1/auth/refresh")
      .send({ refreshToken: firstRefresh });
    expect(rotated.status).toBe(200);
    const secondRefresh = rotated.body.refreshToken as string;
    expect(secondRefresh).not.toBe(firstRefresh);

    const reused = await request(app.getHttpServer())
      .post("/v1/auth/refresh")
      .send({ refreshToken: firstRefresh });
    expect(reused.status).toBe(401);
    expect(reused.body.error.code).toBe("invalid_refresh");

    const family = await request(app.getHttpServer())
      .post("/v1/auth/refresh")
      .send({ refreshToken: secondRefresh });
    expect(family.status).toBe(401);
    expect(family.body.error.code).toBe("invalid_refresh");
  });

  it("lets only one of two simultaneous refreshes succeed", async () => {
    const registered = await request(app.getHttpServer())
      .post("/v1/auth/register")
      .send({
        email: `race-${Date.now()}@example.com`,
        password,
      });
    expect(registered.status).toBe(201);
    const refreshToken = registered.body.tokens.refreshToken as string;
    const [first, second] = await Promise.all([
      request(app.getHttpServer())
        .post("/v1/auth/refresh")
        .send({ refreshToken }),
      request(app.getHttpServer())
        .post("/v1/auth/refresh")
        .send({ refreshToken }),
    ]);
    const statuses = [first.status, second.status].sort();
    expect(statuses).toEqual([200, 401]);
    const rejected = first.status === 401 ? first : second;
    expect(rejected.body.error.code).toBe("invalid_refresh");
    const again = await request(app.getHttpServer())
      .post("/v1/auth/refresh")
      .send({ refreshToken });
    expect(again.status).toBe(401);
    expect(again.body.error.code).toBe("invalid_refresh");
  });

  it("rejects a short password and logs out idempotently", async () => {
    const invalid = await request(app.getHttpServer())
      .post("/v1/auth/register")
      .send({ email: "short@example.com", password: "short" });
    expect(invalid.status).toBe(400);
    expect(invalid.body.error.code).toBe("validation_error");
    expect(invalid.body.error.details).toEqual(
      expect.arrayContaining([
        expect.objectContaining({
          field: "password",
          message: "Must be at least 8 characters.",
        }),
      ]),
    );

    const session = await request(app.getHttpServer())
      .post("/v1/auth/login")
      .send({ email, password });
    const refreshToken = session.body.tokens.refreshToken as string;
    const accessToken = session.body.tokens.accessToken as string;

    const loggedOut = await request(app.getHttpServer())
      .post("/v1/auth/logout")
      .send({ refreshToken });
    expect(loggedOut.status).toBe(204);
    expect(loggedOut.body).toEqual({});

    const again = await request(app.getHttpServer())
      .post("/v1/auth/logout")
      .send({ refreshToken });
    expect(again.status).toBe(204);

    const still = await request(app.getHttpServer())
      .get("/v1/users/me")
      .set("Authorization", `Bearer ${accessToken}`);
    expect(still.status).toBe(200);

    const refreshed = await request(app.getHttpServer())
      .post("/v1/auth/refresh")
      .send({ refreshToken });
    expect(refreshed.status).toBe(401);
  });
});

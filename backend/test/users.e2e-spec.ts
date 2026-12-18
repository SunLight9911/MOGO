import { INestApplication } from "@nestjs/common";
import request from "supertest";
import { createApp } from "./create-app";

describe("users", () => {
  let app: INestApplication;
  const email = `user-${Date.now()}@example.com`;
  const password = "correct-horse";

  beforeAll(async () => {
    app = await createApp();
  });

  afterAll(async () => {
    await app?.close();
  });

  async function session(): Promise<{ access: string }> {
    const response = await request(app.getHttpServer())
      .post("/v1/auth/register")
      .send({ email, password });
    expect(response.status).toBe(201);
    return { access: response.body.tokens.accessToken as string };
  }

  it("requires a bearer token", async () => {
    const missing = await request(app.getHttpServer()).get("/v1/users/me");
    expect(missing.status).toBe(401);
    expect(missing.body.error.code).toBe("unauthorized");

    const bad = await request(app.getHttpServer())
      .get("/v1/users/me")
      .set("Authorization", "Bearer not-a-token");
    expect(bad.status).toBe(401);
  });

  it("reads, updates, and deletes the current user", async () => {
    const { access } = await session();
    const me = await request(app.getHttpServer())
      .get("/v1/users/me")
      .set("Authorization", `Bearer ${access}`);
    expect(me.status).toBe(200);
    expect(me.body.email).toBe(email);
    expect(me.body.displayName).toBeNull();

    const renamed = await request(app.getHttpServer())
      .patch("/v1/users/me")
      .set("Authorization", `Bearer ${access}`)
      .send({ displayName: "Сараа" });
    expect(renamed.status).toBe(200);
    expect(renamed.body.displayName).toBe("Сараа");

    const cleared = await request(app.getHttpServer())
      .patch("/v1/users/me")
      .set("Authorization", `Bearer ${access}`)
      .send({ displayName: null });
    expect(cleared.status).toBe(200);
    expect(cleared.body.displayName).toBeNull();

    const empty = await request(app.getHttpServer())
      .patch("/v1/users/me")
      .set("Authorization", `Bearer ${access}`)
      .send({});
    expect(empty.status).toBe(400);
    expect(empty.body.error.code).toBe("validation_error");

    const removed = await request(app.getHttpServer())
      .delete("/v1/users/me")
      .set("Authorization", `Bearer ${access}`);
    expect(removed.status).toBe(204);

    const after = await request(app.getHttpServer())
      .get("/v1/users/me")
      .set("Authorization", `Bearer ${access}`);
    expect(after.status).toBe(401);

    const deletedAgain = await request(app.getHttpServer())
      .delete("/v1/users/me")
      .set("Authorization", `Bearer ${access}`);
    expect(deletedAgain.status).toBe(401);
    expect(deletedAgain.body.error.code).toBe("unauthorized");
  });
});

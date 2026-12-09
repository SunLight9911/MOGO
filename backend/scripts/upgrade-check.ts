import { spawnSync } from "node:child_process";
import { existsSync, readFileSync, renameSync } from "node:fs";
import path from "node:path";
import { Client } from "pg";

const followUpDir = path.resolve(
  "prisma/migrations/20261209102500_review_followups",
);
const hiddenDir = "/tmp/mogo-followup-migration";

function restoreFollowUp(): void {
  if (existsSync(hiddenDir) && !existsSync(followUpDir)) {
    renameSync(hiddenDir, followUpDir);
  }
}

function hideFollowUp(): void {
  restoreFollowUp();
  renameSync(followUpDir, hiddenDir);
}

function migrate(databaseUrl: string): void {
  const result = spawnSync(
    path.resolve("node_modules/.bin/prisma"),
    ["migrate", "deploy"],
    {
      cwd: process.cwd(),
      env: { ...process.env, DATABASE_URL: databaseUrl },
      stdio: "inherit",
    },
  );
  if (result.status !== 0) {
    throw new Error(`prisma migrate deploy exited ${result.status}`);
  }
}

async function runFile(databaseUrl: string, file: string): Promise<void> {
  const client = new Client({ connectionString: databaseUrl });
  await client.connect();
  try {
    await client.query(readFileSync(file, "utf8"));
  } finally {
    await client.end();
  }
}

async function recreateDatabase(adminUrl: string, name: string): Promise<void> {
  const client = new Client({ connectionString: adminUrl });
  await client.connect();
  try {
    await client.query(
      "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = $1 AND pid <> pg_backend_pid()",
      [name],
    );
    await client.query(`DROP DATABASE IF EXISTS "${name}"`);
    await client.query(`CREATE DATABASE "${name}"`);
  } finally {
    await client.end();
  }
}

async function main(): Promise<void> {
  const adminUrl = process.env.DATABASE_URL;
  if (!adminUrl) {
    throw new Error("DATABASE_URL is not set");
  }
  const upgradeUrl = new URL(adminUrl);
  upgradeUrl.pathname = "/mogo_upgrade";
  const databaseUrl = upgradeUrl.toString();

  await recreateDatabase(adminUrl, "mogo_upgrade");
  try {
    hideFollowUp();
    migrate(databaseUrl);
    await runFile(databaseUrl, path.resolve("scripts/upgrade-before.sql"));
  } finally {
    restoreFollowUp();
  }
  migrate(databaseUrl);
  await runFile(databaseUrl, path.resolve("scripts/upgrade-assert.sql"));
  console.log("Upgrade check passed on mogo_upgrade");
}

main().catch((error: unknown) => {
  restoreFollowUp();
  console.error(error);
  process.exitCode = 1;
});

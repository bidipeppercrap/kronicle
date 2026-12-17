import { count, eq } from "drizzle-orm";
import { drizzle } from "drizzle-orm/d1";
import type { BatchItem } from "drizzle-orm/batch";
import { type Unzipped, strFromU8, unzipSync } from "fflate";
import { Hono } from "hono";
import { HTTPException } from "hono/http-exception";
import {
  entities,
  entityRevisions,
  media,
  relationships,
  settings,
} from "../db/schema";
import { manifestSchema, type Manifest } from "../lib/backup";
import { AI_SETTING_KEYS } from "../lib/settings";
import { now } from "../lib/util";
import type { Bindings } from "../types";

const app = new Hono<{ Bindings: Bindings }>();

function bad(message: string): never {
  throw new HTTPException(400, { message });
}

function unique(values: string[], label: string) {
  const set = new Set(values);
  if (set.size !== values.length) bad(`Duplicate ${label} in backup`);
  return set;
}

/** Check the complete archive before writing to either store. */
function readManifest(files: Unzipped): Manifest {
  const bytes = files["kronicle.json"];
  if (!bytes) bad("Zip is missing kronicle.json");
  let raw: unknown;
  try {
    raw = JSON.parse(strFromU8(bytes));
  } catch {
    bad("kronicle.json is not valid JSON");
  }
  const parsed = manifestSchema.safeParse(raw);
  if (!parsed.success) {
    const field = parsed.error.issues[0].path.join(".") || "manifest";
    bad(`Incomplete or invalid backup (${field})`);
  }

  const { entities, relationships, revisions, media } = parsed.data;
  const ids = unique(entities.map((e) => e.id), "entity ID");
  unique(entities.map((e) => e.slug), "slug");
  unique(relationships.map((r) => r.id), "relationship ID");
  unique(
    relationships.map((r) => [r.source_id, r.target_id, r.type].join("/")),
    "relationship"
  );
  unique(revisions.map((r) => r.id), "revision ID");
  unique(media.map((m) => m.id), "media ID");
  unique(media.map((m) => m.r2_key), "media file");
  for (const e of entities) {
    if (e.parent_id && (!ids.has(e.parent_id) || e.id === e.parent_id)) {
      bad("Invalid parent in backup");
    }
  }
  for (const r of relationships) {
    if (!ids.has(r.source_id) || !ids.has(r.target_id)) bad("Invalid relationship in backup");
  }
  for (const r of revisions) {
    if (!ids.has(r.entity_id)) bad("Invalid revision in backup");
  }
  for (const m of media) {
    if (!ids.has(m.entity_id)) bad("Invalid media reference in backup");
    if (!files[m.r2_key]?.length) bad("Backup contains missing or empty media");
  }
  return parsed.data;
}

/**
 * POST /api/import?replace=true — restore a kronicle export zip into D1 + R2.
 * A replacement switches to staged files in a single D1 transaction. It never
 * overwrites or removes R2 objects that the current vault may still depend on.
 */
app.post("/import", async (c) => {
  const db = drizzle(c.env.DB);
  const replace = c.req.query("replace") === "true";

  // The web proxy posts the raw zip bytes; also accept a multipart 'file' field.
  const contentType = c.req.header("content-type") ?? "";
  let bytes: Uint8Array;
  if (contentType.includes("multipart/form-data")) {
    const form = await c.req.parseBody();
    if (!(form.file instanceof File)) bad("Multipart field 'file' is required");
    bytes = new Uint8Array(await form.file.arrayBuffer());
  } else {
    bytes = new Uint8Array(await c.req.arrayBuffer());
  }
  if (!bytes.length) bad("Empty request body");

  let unzipped: Unzipped;
  try {
    unzipped = unzipSync(bytes, {
      // Markdown is a convenience copy. Only expand the restore payload.
      filter: ({ name }) => name === "kronicle.json" || name.startsWith("media/"),
    });
  } catch {
    bad("Not a valid zip file");
  }

  const manifest = readManifest(unzipped);
  if (replace && !manifest.entities.length) {
    bad("Cannot replace the vault with an empty backup");
  }

  const existing = await db.select({ n: count() }).from(entities).get();
  if ((existing?.n ?? 0) > 0 && !replace) {
    throw new HTTPException(409, {
      message: "Vault is not empty. Re-run with ?replace=true to overwrite it.",
    });
  }

  // Queue the deletes without executing them. Any staging failure leaves D1
  // untouched, and a failed insert in the batch rolls back the entire swap.
  const stmts: BatchItem<"sqlite">[] = [];
  if (replace) {
    stmts.push(
      db.delete(relationships),
      db.delete(media),
      db.delete(entityRevisions),
      db.delete(entities),
    );
  }

  // Insert entities with parent_id cleared, then re-link in a second pass — this
  // sidesteps any self-referential FK ordering issue regardless of array order.
  const relink: BatchItem<"sqlite">[] = [];
  for (const e of manifest.entities) {
    stmts.push(
      db.insert(entities).values({
        ...e,
        parent_id: null,
        metadata: JSON.stringify(e.metadata),
      })
    );
    if (e.parent_id) {
      relink.push(
        db
          .update(entities)
          .set({ parent_id: e.parent_id })
          .where(eq(entities.id, e.id))
      );
    }
  }
  stmts.push(...relink);

  for (const r of manifest.relationships) {
    stmts.push(
      db.insert(relationships).values({
        ...r,
        metadata: JSON.stringify(r.metadata),
      })
    );
  }
  for (const rev of manifest.revisions) {
    stmts.push(db.insert(entityRevisions).values(rev));
  }
  // Archive keys can match live files. Stage every blob under a fresh key and
  // keep previous objects for recovery, even after a successful replacement.
  for (const { r2_key, content_type, ...row } of manifest.media) {
    const key = `media/${crypto.randomUUID()}/${r2_key.split("/").pop()}`;
    const staged = await c.env.MEDIA.put(key, unzipped[r2_key], {
      onlyIf: new Headers({ "If-None-Match": "*" }),
      httpMetadata: { contentType: content_type ?? "application/octet-stream" },
    });
    if (!staged) throw new HTTPException(500, { message: "Could not stage backup media" });
    stmts.push(db.insert(media).values({ ...row, r2_key: key }));
  }
  const ts = now();
  for (const [key, value] of Object.entries(manifest.settings)) {
    if (key === AI_SETTING_KEYS.apiKey) continue; // never import a secret key
    stmts.push(
      db
        .insert(settings)
        .values({ key, value, updated_at: ts })
        .onConflictDoUpdate({ target: settings.key, set: { value, updated_at: ts } })
    );
  }

  if (stmts.length) {
    await db.batch(stmts as [BatchItem<"sqlite">, ...BatchItem<"sqlite">[]]);
  }

  return c.json({
    imported: {
      entities: manifest.entities.length,
      relationships: manifest.relationships.length,
      revisions: manifest.revisions.length,
      media: manifest.media.length,
    },
  });
});

export default app;

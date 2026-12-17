import { z } from "zod";
import { ENTITY_TYPES, RELATIONSHIP_TYPES, STATUSES } from "../db/schema";
import { SLUG_PATTERN } from "./slug";

/**
 * Shared types and helpers for the export/import round-trip (DESIGN.md,
 * "Export (Portability)"). The zip carries two payloads for two audiences:
 *
 *   kronicle.json   — the lossless manifest; import reads ONLY this.
 *   <type>/<slug>.md — one human-/Obsidian-facing Markdown file per entity.
 *   media/<…>       — raw bytes for every media object.
 *
 * Because import is driven by kronicle.json, we never parse the Markdown back —
 * the frontmatter writer below is a one-way convenience, not a contract.
 */

export const BACKUP_VERSION = 1;

// Keep the exported shape and the preflight validator in sync. Missing fields
// must not silently become empty prose or empty collections during a restore.
const id = z.string().regex(/^[A-Za-z0-9_-]+$/);
const timestamp = z.string().datetime({ offset: true });
const row = z.object({ id, created_at: timestamp });
export const manifestSchema = z.object({
  version: z.literal(BACKUP_VERSION),
  exported_at: timestamp,
  entities: z.array(row.extend({
    slug: z.string().regex(SLUG_PATTERN),
    type: z.enum(ENTITY_TYPES),
    parent_id: id.nullable(),
    name: z.string().regex(/\S/),
    status: z.enum(STATUSES),
    summary: z.string(),
    content: z.string(),
    metadata: z.record(z.unknown()),
    updated_at: timestamp,
  })),
  relationships: z.array(row.extend({
    source_id: id,
    target_id: id,
    type: z.string().refine((t) => RELATIONSHIP_TYPES.some((type) => type === t)),
    label: z.string().nullable(),
    metadata: z.record(z.unknown()),
  })),
  revisions: z.array(row.extend({
    entity_id: id,
    content: z.string(),
  })),
  media: z.array(row.extend({
    entity_id: id,
    r2_key: z.string().regex(/^media\/[A-Za-z0-9_-]+\/[A-Za-z0-9._-]+$/),
    media_type: z.string().min(1),
    alt_text: z.string().nullable(),
    content_type: z.string().nullable(),
  })),
  settings: z.record(z.string()),
});

export type Manifest = z.infer<typeof manifestSchema>;
export type ManifestEntity = Manifest["entities"][number];
export type ManifestMedia = Manifest["media"][number];

// JSON scalars/arrays are valid YAML flow scalars, so JSON.stringify gives us a
// correctly quoted-and-escaped frontmatter value for free — no YAML lib needed.
function yaml(value: unknown): string {
  return JSON.stringify(value);
}

/** Render one entity as a Markdown file: YAML frontmatter + prose. */
export function entityMarkdown(
  e: ManifestEntity,
  slugById: Map<string, string>
): string {
  const meta = e.metadata ?? {};
  const lines = [
    `slug: ${yaml(e.slug)}`,
    `type: ${yaml(e.type)}`,
    `name: ${yaml(e.name)}`,
    `status: ${yaml(e.status)}`,
  ];
  if (e.summary) lines.push(`summary: ${yaml(e.summary)}`);
  if (Array.isArray(meta.tags) && meta.tags.length) {
    lines.push(`tags: ${yaml(meta.tags)}`);
  }
  if (typeof meta.era === "string") lines.push(`era: ${yaml(meta.era)}`);
  if (e.parent_id && slugById.has(e.parent_id)) {
    lines.push(`parent: ${yaml(slugById.get(e.parent_id))}`);
  }
  lines.push(`created_at: ${yaml(e.created_at)}`);
  lines.push(`updated_at: ${yaml(e.updated_at)}`);
  return `---\n${lines.join("\n")}\n---\n\n${e.content}\n`;
}

interface DetailRow {
	key: string;
	value: string;
	original?: { key: string; value: unknown };
}

function display(value: unknown): string {
	return typeof value === 'string' ? value : JSON.stringify(value);
}

export function toRows(metadata: Record<string, unknown>): DetailRow[] {
	return Object.entries(metadata)
		.filter(([key]) => key !== 'tags')
		.map(([key, value]) => ({ key, value: display(value), original: { key, value } }));
}

function parseValue(raw: string): unknown {
	const v = raw.trim();
	if (v === 'true') return true;
	if (v === 'false') return false;
	if (v !== '' && Number.isFinite(Number(v))) return Number(v);
	return raw;
}

// The API replaces metadata as a whole. Editing one field must not coerce
// other fields (e.g. "004", false, null, arrays or nested objects) to text.
export function fromRows(rows: DetailRow[], tags: string[], originalTags: unknown) {
	const fields: Record<string, unknown> = Object.create(null);
	let error = '';
	for (const { key, value, original } of rows) {
		const field = original?.key === key ? key : key.trim();
		if (!field && original?.key !== field) {
			if (value || original) error = 'Name the field or remove it.';
			continue;
		}
		if (field === 'tags' || Object.hasOwn(fields, field)) {
			error = 'Each field needs a unique name. Use Tags for tags.';
			continue;
		}
		fields[field] =
			original && value === display(original.value) ? original.value : parseValue(value);
	}
	if (tags.length || Array.isArray(originalTags)) fields.tags = tags;
	const json = JSON.stringify(fields);
	return { json, error };
}

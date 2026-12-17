import assert from 'node:assert/strict';
import test from 'node:test';
import { renderMarkdown } from '../src/lib/markdown.ts';
import { fromRows, toRows } from '../src/routes/entities/[slug]/edit/metadata.ts';

test('reading and editing one metadata value preserves all other JSON types', () => {
	const metadata = { tags: ['sea'], code: '004', flag: 'true', port: { x: 9 }, list: [1, 2], empty: null, age: 6 };
	const rows = toRows(metadata);
	const snapshot = () => JSON.parse(fromRows(rows, metadata.tags, metadata.tags).json);
	assert.deepEqual(snapshot(), metadata);
	rows.find(row => row.key === 'age').value = '7';
	assert.deepEqual(snapshot(), { ...metadata, age: 7 });
});

test('duplicate details and attempts to overwrite the tags field block autosave', () => {
	const rows = toRows({ age: 1 });
	for (const key of [' age ', 'tags', '']) {
		assert.ok(fromRows([...rows, { key, value: '0' }], [], undefined).error);
	}
});

test('Markdown still renders prose, links, media and wikilinks', () => {
	const html = renderMarkdown('**Sea** [[tide|The tide]] [shore](/shore) ![sky](https://example.org/sky.jpg)');
	assert.match(html, /<strong>Sea<\/strong>/);
	assert.match(html, /href="\/entities\/tide">The tide<\/a>/);
	assert.match(html, /href="\/shore"/);
	assert.match(html, /src="https:\/\/example.org\/sky.jpg"/);
});

test('raw HTML and executable links remain inert in Markdown and AI responses', () => {
	const html = renderMarkdown('<script>alert(1)</script>\n\n[unsafe](javascript:alert) ![image](data:text/html,abc) [[tide|<img src=x>]]');
	assert.doesNotMatch(html, /<script|<img|href="javascript:/i);
	assert.match(html, /&lt;script&gt;/);
});

import { apiGet, apiSend } from '$lib/server/api';
import type { Diagnostics, Entity, ListResponse } from '$lib/types';
import { fail } from '@sveltejs/kit';
import type { Actions, PageServerLoad } from './$types';

export const load: PageServerLoad = async ({ fetch }) => {
	const [stubs, drafts, canon, rejected, all, report] = await Promise.all([
		apiGet<ListResponse<Entity>>(fetch, '/entities?status=stub&limit=4'),
		apiGet<ListResponse<Entity>>(fetch, '/entities?status=draft&limit=6'),
		apiGet<ListResponse<Entity>>(fetch, '/entities?status=canon&limit=6'),
		apiGet<ListResponse<Entity>>(fetch, '/entities?status=rejected&limit=6'),
		apiGet<ListResponse<Entity>>(fetch, '/entities?limit=1'),
		apiGet<Diagnostics>(fetch, '/diagnostics')
	]);

	return {
		stubs: stubs.items,
		// Stubs have their own inbox, so even a long capture session leaves
		// recently edited manuscripts visible.
		recent: [...drafts.items, ...canon.items, ...rejected.items]
			.sort((a, b) => b.updated_at.localeCompare(a.updated_at))
			.slice(0, 6),
		counts: {
			stub: stubs.total,
			draft: drafts.total,
			canon: canon.total,
			total: all.total
		},
		health: {
			brokenLinks: report.broken_links.length,
			orphans: report.orphans.length,
			staleStubs: report.stale_stubs.length
		}
	};
};

export const actions: Actions = {
	capture: async ({ request, fetch }) => {
		const form = await request.formData();
		const name = String(form.get('name') ?? '').trim();
		const note = String(form.get('note') ?? '').trim();
		if (!name) return fail(400, { error: 'Give the idea a name first.' });

		const res = await apiSend<Entity>(fetch, 'POST', '/entities', {
			name,
			...(note ? { summary: note } : {})
		});
		if (!res.ok) return fail(res.status, { error: res.message ?? 'Capture failed.' });
		return { captured: res.data };
	}
};

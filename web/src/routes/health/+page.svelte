<script lang="ts">
	import EntityRow from '$lib/components/EntityRow.svelte';
	import { timeAgo } from '$lib/format';
	import { HeartPulse, Hourglass, Link2Off, PenLine, Unplug } from '@lucide/svelte';
	import type { PageData } from './$types';

	let { data }: { data: PageData } = $props();

	const report = $derived(data.report);
	const clean = $derived(
		!report.broken_links.length && !report.orphans.length && !report.stale_stubs.length
	);
</script>

<svelte:head>
	<title>Vault health · Kronicle</title>
</svelte:head>

<div class="page-shell max-w-5xl">
	<h1 class="page-title mb-3">Vault health</h1>
	<p class="mb-8 text-sm text-ink-muted">
		Review broken links, disconnected entries and older ideas. This report refreshes on each visit.
	</p>

	{#if clean}
		<div class="rounded-xl border border-dashed border-line px-6 py-14 text-center">
			<HeartPulse class="mx-auto mb-3 size-6 text-status-canon" />
			<p class="font-prose text-lg text-ink-muted italic">All threads accounted for.</p>
			<p class="mt-1 text-sm text-ink-faint">
				No broken links, no orphaned entities, no stubs gathering dust.
			</p>
		</div>
	{/if}

	{#if report.broken_links.length}
		<section class="mb-10">
			<div class="mb-4 flex flex-wrap items-center gap-2">
				<Link2Off class="size-4 text-status-rejected" />
				<h2 class="font-prose text-lg font-semibold text-ink">Broken links</h2>
				<span class="text-xs text-ink-faint">
					Links to missing entities
				</span>
			</div>
			<ul class="vault-list">
				{#each report.broken_links as item (item.id + '/' + item.missing_slug)}
					<li class="flex flex-wrap items-baseline gap-2 px-4 py-3 hover:bg-inset/60">
						<code class="max-w-full font-mono text-sm text-status-rejected">
							[[{item.missing_slug}]]
						</code>
						{#if item.count > 1}
							<span class="shrink-0 text-xs text-ink-faint">×{item.count}</span>
						{/if}
						<span class="min-w-20 flex-1 text-sm text-ink-muted">
							in <a href="/entities/{item.slug}" class="text-accent-ink hover:underline"
								>{item.name}</a
							>
						</span>
						<a
							href="/entities/{item.slug}/edit"
							class="flex shrink-0 items-center gap-1 text-xs text-ink-faint transition-colors hover:text-accent-ink"
						>
							<PenLine class="size-3" /> Edit
						</a>
					</li>
				{/each}
			</ul>
		</section>
	{/if}

	{#if report.orphans.length}
		<section class="mb-10">
			<div class="mb-4 flex flex-wrap items-center gap-2">
				<Unplug class="size-4 text-status-stub" />
				<h2 class="font-prose text-lg font-semibold text-ink">Orphans</h2>
				<span class="text-xs text-ink-faint">
					No relationships, mentions, parents or children
				</span>
			</div>
			<div class="vault-list">
				{#each report.orphans as entity (entity.id)}
					<EntityRow {entity} />
				{/each}
			</div>
		</section>
	{/if}

	{#if report.stale_stubs.length}
		<section class="mb-10">
			<div class="mb-4 flex flex-wrap items-center gap-2">
				<Hourglass class="size-4 text-status-stub" />
				<h2 class="font-prose text-lg font-semibold text-ink">Older stubs</h2>
				<span class="text-xs text-ink-faint">Created over two weeks ago</span>
			</div>
			<div class="vault-list">
				{#each report.stale_stubs as entity (entity.id)}
					<EntityRow {entity} />
				{/each}
			</div>
			<p class="mt-2 px-3 text-xs text-ink-faint">
				The oldest stub was last edited {timeAgo(report.stale_stubs[0].updated_at)}.
			</p>
		</section>
	{/if}
</div>

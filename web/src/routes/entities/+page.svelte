<script lang="ts">
	import { goto } from '$app/navigation';
	import { navigating, page } from '$app/state';
	import EntityRow from '$lib/components/EntityRow.svelte';
	import { onDestroy } from 'svelte';
	import TypeIcon from '$lib/components/TypeIcon.svelte';
	import { STATUS_DOT } from '$lib/entityMeta';
	import { ENTITY_TYPES, STATUSES, STATUS_LABELS, TYPE_PLURALS } from '$lib/types';
	import { ChevronLeft, ChevronRight, LibraryBig, Plus, Search, X } from '@lucide/svelte';
	import type { PageData } from './$types';

	let { data }: { data: PageData } = $props();

	let searchValue = $derived(data.filters.search);
	onDestroy(() => clearTimeout(searchTimer));

	// Results fade softly while a filter navigation is in flight.
	const loading = $derived(navigating.to?.url.pathname === '/entities');

	let searchTimer: ReturnType<typeof setTimeout> | undefined;

	function submitSearch() {
		clearTimeout(searchTimer);
		const next = searchValue.trim() || null;
		if (next === (data.filters.search || null)) return;
		goto(buildUrl({ q: next }), { keepFocus: true });
	}

	function onSearchInput() {
		clearTimeout(searchTimer);
		searchTimer = setTimeout(submitSearch, 300);
	}

	function buildUrl(patch: Record<string, string | null>): string {
		const params = new URLSearchParams(page.url.searchParams);
		params.delete('page'); // any filter change resets pagination
		for (const [k, v] of Object.entries(patch)) {
			if (v === null || v === '') params.delete(k);
			else params.set(k, v);
		}
		const qs = params.toString();
		return qs ? `/entities?${qs}` : '/entities';
	}

	const lastPage = $derived(Math.max(1, Math.ceil(data.total / data.pageSize)));

	function pageUrl(n: number): string {
		const params = new URLSearchParams(page.url.searchParams);
		if (n <= 1) params.delete('page');
		else params.set('page', String(n));
		const qs = params.toString();
		return qs ? `/entities?${qs}` : '/entities';
	}
</script>

<svelte:head>
	<title>Entities · Kronicle</title>
</svelte:head>

<div class="page-shell">
	<div class="mb-6 flex flex-wrap items-center justify-between gap-3">
		<h1 class="page-title">Entities</h1>
		<a
			href="/entities/new{data.filters.type ? `?type=${data.filters.type}` : ''}"
			class="primary-action"
		>
			<Plus size={17} /> New entity
		</a>
	</div>

	<nav class="type-list mb-6 grid grid-cols-5 gap-1.5 xl:grid-cols-10" aria-label="Entity type">
		<a class="filter" aria-current={!data.filters.type ? 'page' : undefined} href={buildUrl({ type: null })}>
			<LibraryBig size={20} />
			All
		</a>
		{#each ENTITY_TYPES as type}
			<a class="filter" href={buildUrl({ type })} aria-current={data.filters.type === type ? 'page' : undefined}>
				<TypeIcon {type} class="size-5" />
				{TYPE_PLURALS[type]}
			</a>
		{/each}
	</nav>

	<!-- Status chips + search -->
	<div class="mb-5 flex flex-wrap items-center gap-2">
		{#if data.filters.tag}
			<a
				href={buildUrl({ tag: null })}
				title="Clear tag filter"
				class="flex items-center gap-1 rounded-full border border-accent bg-accent-soft px-2.5 py-1 max-w-full wrap-anywhere text-xs font-medium text-accent-ink transition-colors hover:opacity-80"
			>
				#{data.filters.tag}
				<X class="size-3" />
			</a>
		{/if}
		{#each STATUSES as status (status)}
			<a
				href={buildUrl({ status: data.filters.status === status ? null : status })}
				class="flex items-center gap-1.5 rounded-full border px-2.5 py-1 text-xs font-medium transition-colors
				{data.filters.status === status
					? 'border-accent bg-accent-soft text-accent-ink'
					: 'border-line text-ink-muted hover:border-ink-faint hover:text-ink'}"
			>
				<span class="size-1.5 rounded-full {STATUS_DOT[status]}"></span>
				{STATUS_LABELS[status]}
			</a>
		{/each}

		<form
			class="ml-auto flex w-full items-center gap-2 rounded-lg border border-line bg-surface px-3 py-2 sm:w-60 focus-within:border-accent"
			onsubmit={(e) => {
				e.preventDefault();
				submitSearch();
			}}
		>
			<Search class="size-3.5 shrink-0 text-ink-faint {loading ? 'animate-pulse text-accent' : ''}" />
			<input
				bind:value={searchValue}
				oninput={onSearchInput}
				placeholder="Filter entities…"
				aria-label="Filter entities"
				class="min-w-0 flex-1 bg-transparent py-0.5 text-sm text-ink outline-none placeholder:text-ink-faint"
			/>
		</form>
	</div>

	<div class="transition-opacity duration-300 {loading ? 'opacity-40' : 'opacity-100'}">
	{#if data.items.length}
		<p class="mb-3 text-sm text-ink-muted" aria-live="polite">
			{data.total}
			{data.total === 1 ? 'entity' : 'entities'}
			{#if data.filters.search}matching “{data.filters.search}”{/if}
		</p>
		<div class="vault-list">
			{#each data.items as entity (entity.id)}
				<EntityRow {entity} showType={!data.filters.type} />
			{/each}
		</div>

		{#if lastPage > 1}
			<div class="mt-6 flex items-center justify-center gap-4 text-sm">
				{#if data.page > 1}
					<a
						href={pageUrl(data.page - 1)}
						class="flex items-center gap-1 text-ink-muted hover:text-accent-ink"
					>
						<ChevronLeft class="size-4" /> Newer
					</a>
				{/if}
				<span class="text-xs text-ink-faint">page {data.page} of {lastPage}</span>
				{#if data.page < lastPage}
					<a
						href={pageUrl(data.page + 1)}
						class="flex items-center gap-1 text-ink-muted hover:text-accent-ink"
					>
						Older <ChevronRight class="size-4" />
					</a>
				{/if}
			</div>
		{/if}
	{:else}
		<div class="py-16 text-center">
			<p class="font-prose text-lg text-ink-muted italic">Nothing here yet.</p>
			<p class="mt-1 text-sm text-ink-faint">
				{#if data.filters.search || data.filters.status || data.filters.type || data.filters.tag || data.page > 1}
					<a class="font-medium text-accent-ink underline" href="/entities">Clear filters and show all entities</a>
				{:else}
					Choose New entity to start your vault.
				{/if}
			</p>
		</div>
	{/if}
	</div>
</div>

<style>
	.filter {
		display: flex;
		flex-direction: column;
		align-items: center;
		justify-content: center;
		min-width: 0;
		gap: .45rem;
		padding: .75rem .15rem;
		background: var(--surface);
		border: 1px solid var(--line-soft);
		border-radius: .7rem;
		font-size: .75rem;
		font-weight: 500;
		color: var(--ink-muted);
	}
	.filter:hover { border-color: var(--ink-faint); }
	.filter[aria-current] { background: var(--accent-soft); border-color: var(--accent); color: var(--accent-ink); }
	@media (max-width: 31rem) {
		.type-list { display: flex; overflow-x: auto; padding: 3px 2px .5rem; scrollbar-width: thin; }
		.filter { flex: 0 0 max(5.25rem, 27%); }
	}
</style>

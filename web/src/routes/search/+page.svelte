<script lang="ts">
	import { goto } from '$app/navigation';
	import { onDestroy } from 'svelte';
	import EntityRow from '$lib/components/EntityRow.svelte';
	import TypeIcon from '$lib/components/TypeIcon.svelte';
	import { ENTITY_TYPES, TYPE_PLURALS, type Entity, type EntityType } from '$lib/types';
	import { Search } from '@lucide/svelte';
	import type { PageData } from './$types';

	let { data }: { data: PageData } = $props();

	let query = $derived(data.q);
	onDestroy(() => clearTimeout(searchTimer));

	let searchTimer: ReturnType<typeof setTimeout> | undefined;

	function navigate() {
		clearTimeout(searchTimer);
		const q = query.trim();
		if (q === data.q) return;
		goto(q ? `/search?q=${encodeURIComponent(q)}` : '/search', { keepFocus: true });
	}

	function onInput() {
		clearTimeout(searchTimer);
		searchTimer = setTimeout(navigate, 300);
	}

	const grouped = $derived(
		ENTITY_TYPES.map((type: EntityType) => ({
			type,
			items: data.items.filter((e: Entity) => e.type === type)
		})).filter((g) => g.items.length > 0)
	);
</script>

<svelte:head>
	<title>{data.q ? `“${data.q}” · ` : ''}Search · Kronicle</title>
</svelte:head>

<div class="page-shell max-w-5xl">
	<h1 class="page-title mb-6">Search</h1>
	<form action="/search" method="GET"
		onsubmit={(e) => {
			e.preventDefault();
			navigate();
		}}
		class="flex items-center gap-3 rounded-xl border border-line bg-surface px-3 focus-within:border-accent"
	>
		<Search class="size-5 shrink-0 text-ink-faint" />
		<!-- svelte-ignore a11y_autofocus -->
		<input
			bind:value={query}
			oninput={onInput}
			autofocus
			name="q"
			aria-label="Search the vault"
			placeholder="Search your vault…"
			class="min-w-0 flex-1 bg-transparent py-4 font-prose text-lg text-ink outline-none placeholder:text-ink-faint"
		/>
		<button
			type="submit"
			class="primary-action my-2 shrink-0"
		>
			Search
		</button>
	</form>

	{#if data.q}
		<p class="mt-4 px-1 text-sm text-ink-muted">
			{data.total}
			{data.total === 1 ? 'result' : 'results'} for
			<span class="font-prose italic">“{data.q}”</span>
		</p>

		{#each grouped as group (group.type)}
			<section class="mt-8">
				<h2 class="mb-2 flex items-center gap-2 px-3 text-xs font-medium tracking-wider text-ink-faint uppercase">
					<TypeIcon type={group.type} class="size-3.5" />
					{TYPE_PLURALS[group.type]}
					<span class="text-ink-faint/70">· {group.items.length}</span>
				</h2>
				<div class="vault-list">
					{#each group.items as entity (entity.id)}
						<EntityRow {entity} showType={false} />
					{/each}
				</div>
			</section>
		{:else}
			<div class="py-16 text-center">
				<p class="font-prose text-lg text-ink-muted italic">No matches in the vault.</p>
				<p class="mt-1 text-sm text-ink-faint">Search looks across names, summaries, and full prose.</p>
			</div>
		{/each}
	{:else}
		<p class="mt-4 text-sm text-ink-muted">Search across names, summaries and full text. Results are grouped by entity type.</p>
	{/if}
</div>

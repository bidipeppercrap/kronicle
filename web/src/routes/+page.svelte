<script lang="ts">
	import { enhance } from '$app/forms';
	import CaptureLandscape from '$lib/components/CaptureLandscape.svelte';
	import EntityRow from '$lib/components/EntityRow.svelte';
	import TypeIcon from '$lib/components/TypeIcon.svelte';
	import { ENTITY_TYPES, TYPE_LABELS } from '$lib/types';
	import { toast } from '$lib/toast.svelte';
	import { timeAgo } from '$lib/format';
	import {
		ArrowRight, BookOpenCheck, ChevronRight, CircleCheck, Feather, FilePenLine,
		HeartPulse, Inbox, Layers3, Lightbulb, LoaderCircle, NotebookPen, Plus
	} from '@lucide/svelte';
	import type { ActionData, PageData } from './$types';

	let { data, form }: { data: PageData; form: ActionData } = $props();

	let nameInput = $state<HTMLInputElement>();
	let noteOpen = $state(false);
	let capturing = $state(false);

	const stats = $derived([
		{ label: 'Total entities', value: data.counts.total, icon: Layers3, url: '/entities', color: 'text-accent-ink bg-accent-soft' },
		{ label: 'Canon', value: data.counts.canon, icon: BookOpenCheck, url: '/entities?status=canon', color: 'text-status-canon bg-status-canon/10' },
		{ label: 'Drafts', value: data.counts.draft, icon: FilePenLine, url: '/entities?status=draft', color: 'text-status-draft bg-status-draft/10' },
		{ label: 'Stubs', value: data.counts.stub, icon: Lightbulb, url: '/entities?status=stub', color: 'text-status-stub bg-status-stub/10' }
	]);

	const healthNotes = $derived(
		[
			data.health.brokenLinks &&
				`${data.health.brokenLinks} broken ${data.health.brokenLinks === 1 ? 'link' : 'links'}`,
			data.health.orphans && `${data.health.orphans} ${data.health.orphans === 1 ? 'orphan' : 'orphans'}`,
			data.health.staleStubs &&
				`${data.health.staleStubs} stale ${data.health.staleStubs === 1 ? 'stub' : 'stubs'}`
		].filter(Boolean)
	);

	const recent = $derived(data.recent);
</script>

<svelte:head>
	<title>Dashboard · Kronicle</title>
</svelte:head>

<div class="page-shell">
	<header class="mb-6 flex flex-wrap items-center justify-between gap-3">
		<h1 class="page-title">Dashboard</h1>
		<a href="/entities/new" class="primary-action max-sm:px-3">
			<Plus size={17} /> New entity
		</a>
	</header>

	<section class="capture animate-rise" aria-labelledby="capture-title">
		<CaptureLandscape />
		<form
			method="POST"
			action="?/capture"
			use:enhance={({ cancel }) => {
				if (capturing) return cancel();
				capturing = true;
				return async ({ result, update }) => {
					try {
						if (result.type === 'success') {
							const captured = result.data?.captured as { name: string; slug: string };
							toast(`Captured “${captured.name}” as a stub`, 'ok', `/entities/${captured.slug}`);
							noteOpen = false;
						}
						await update();
						if (result.type === 'success') nameInput?.focus();
					} finally {
						capturing = false;
					}
				};
			}}
		>
			<p class="mb-2 flex items-center gap-2 text-[.69rem] font-semibold tracking-[.16em] uppercase">
				<Feather size={17} /> Quick capture
			</p>
			<h2 id="capture-title" class="mb-5 font-prose text-[clamp(1.5rem,2.4vw,2rem)] leading-tight font-semibold tracking-[-.015em]">
				What just struck you?
			</h2>

			<div class="flex items-center gap-1 rounded-[.7rem] border border-[#d6ceba] bg-[#fffefa] p-1.5 focus-within:border-[#205747] focus-within:ring-2 focus-within:ring-[#205747]/15">
				<input
					bind:this={nameInput}
					name="name"
					aria-label="Idea name"
					required
					readonly={capturing}
					autocomplete="off"
					placeholder="Name your idea…"
					class="min-w-0 flex-1 bg-transparent px-2 text-base outline-none placeholder:text-[#6c716a] sm:px-3 sm:text-[.9375rem]"
				/>
				<button type="submit" disabled={capturing} class="primary-action shrink-0 bg-[#205747] px-3 text-[#fffefa] sm:px-4">
					Capture
					{#if capturing}<LoaderCircle size={16} class="animate-spin" />{:else}<ArrowRight size={16} class="max-[390px]:hidden" />{/if}
				</button>
			</div>
			{#if noteOpen}
				<textarea
					name="note"
					rows="2"
					aria-label="Optional note"
					readonly={capturing}
					placeholder="What do you want to remember?"
					class="mt-3 block w-full resize-y rounded-lg border border-[#d6ceba] bg-[#fffefa] px-4 py-3 text-sm placeholder:text-[#6c716a]"
				></textarea>
			{:else}
				<button type="button" onclick={() => (noteOpen = true)} class="mt-3 inline-flex items-center gap-1.5 text-[.8125rem] font-medium hover:underline">
					<NotebookPen size={15} /> Add a note
				</button>
			{/if}
			{#if form?.error}<p role="alert" class="mt-2 text-sm text-[#97312b] dark:text-status-rejected">{form.error}</p>{/if}
		</form>
	</section>

	<nav aria-label="Vault overview" class="mt-5 grid grid-cols-2 gap-3 sm:grid-cols-4 xl:gap-5">
		{#each stats as stat}
			<a href={stat.url} class="group flex items-center gap-3 rounded-xl border border-line-soft bg-surface px-3 py-4 transition-colors hover:border-accent/50 max-[370px]:gap-2 max-[370px]:px-2.5 sm:gap-4 xl:px-5">
				<span class="grid size-10 shrink-0 place-items-center rounded-xl max-[370px]:size-8 xl:size-12 {stat.color}">
					<stat.icon class="size-[1.3rem] xl:size-6" strokeWidth={1.7} />
				</span>
				<span class="flex min-w-0 flex-col gap-1">
					<span class="font-prose text-2xl leading-tight font-semibold tracking-tight tabular-nums group-hover:text-accent-ink xl:text-[1.7rem]">{stat.value}</span>
					<span class="text-xs font-medium text-ink-muted xl:text-[.8125rem]">{stat.label}</span>
				</span>
			</a>
		{/each}
	</nav>

	<div class="mt-9 grid grid-cols-1 items-start gap-7 md:grid-cols-[minmax(0,1.5fr)_minmax(17rem,1fr)] xl:gap-8">
		{#if recent.length}
			<section>
				<div class="section-title">
					<h2>Recently updated</h2>
					<a href="/entities">View all <ArrowRight size={15} /></a>
				</div>
				<div class="vault-list">
					{#each recent as entity (entity.id)}
						<EntityRow {entity} compact />
					{/each}
				</div>
			</section>
		{:else}
			<section>
				<div class="section-title">
					<h2>Create an entity</h2>
				</div>
				<div class="grid grid-cols-3 gap-2.5">
					{#each ENTITY_TYPES as type}
						<a href="/entities/new?type={type}" class="flex flex-col items-center gap-2 rounded-xl border border-line-soft bg-surface px-1 py-4 text-[.8125rem] font-medium transition-colors hover:border-accent/50 hover:text-accent-ink sm:text-sm">
							<TypeIcon {type} class="size-6 text-accent-ink" />
							{TYPE_LABELS[type]}
						</a>
					{/each}
				</div>
			</section>
		{/if}

		<div>
			<section>
				<div class="section-title">
					<h2>Stubs to review</h2>
					{#if data.stubs.length}<a href="/entities?status=stub">View all <ArrowRight size={15}/></a>{/if}
				</div>
				<div class="vault-list">
					{#each data.stubs.slice(0, 4) as entity (entity.id)}
						<a href="/entities/{entity.slug}" class="group flex items-center gap-3 px-4 py-3.5 hover:bg-inset/60">
							<Lightbulb size={17} class="shrink-0 text-status-stub" />
							<span class="min-w-0 flex-1 truncate text-sm font-medium group-hover:text-accent-ink" title={entity.name}>
								{entity.name}
							</span>
							<span class="text-xs text-ink-faint">{timeAgo(entity.updated_at)}</span>
							<ChevronRight size={15} class="shrink-0 text-ink-faint"/>
						</a>
					{:else}
						<div class="px-6 py-7 text-center">
							<Inbox class="mx-auto mb-3 text-accent-ink" size={26} strokeWidth={1.5}/>
							<p class="font-prose font-medium">No stubs to review</p>
							<p class="mx-auto mt-1.5 max-w-64 text-[.8125rem] leading-relaxed text-ink-muted">
								Ideas you save with Quick capture appear here until you change their status.
							</p>
						</div>
					{/each}
				</div>
			</section>

			<a href="/health" class="mt-5 flex items-center gap-3 rounded-xl border border-line-soft bg-surface p-4 transition-colors hover:border-accent/50">
				<HeartPulse size={21} class="shrink-0 text-accent-ink"/>
				<span class="min-w-0 flex-1">
					<span class="block text-sm font-semibold">Vault health</span>
					<span class="mt-1 flex items-center gap-1.5 text-xs leading-relaxed text-ink-muted">
						{#if healthNotes.length}{healthNotes.join(' · ')}{:else}<CircleCheck size={14} class="text-status-canon"/> No issues found{/if}
					</span>
				</span>
				<ChevronRight size={16} class="shrink-0 text-ink-faint" />
			</a>
		</div>
	</div>
</div>

<style>
	.capture {
		position: relative;
		isolation: isolate;
		overflow: hidden;
		border-radius: 1rem;
		background-color: #fff2d8;
		color: #1e3b30;
		border: 1px solid #64471c1f;
		color-scheme: light;
	}
	:global(.dark) .capture {
		color: #f6efdf;
		background: #293f37;
		border-color: var(--line);
	}
	:global(.dark) .capture form > p:first-child, :global(.dark) .capture button[type=button] {
		color: #ecce98;
	}
	.capture :is(input, textarea) {
		color: #1e3b30;
	}
	.capture > form {
		--accent: #205747;
		--ink: #154538;
	}
	.capture form {
		width: min(56%, 35rem);
		padding: clamp(1.5rem, 2.2vw, 2rem);
	}
	.capture form > p:first-child, .capture button[type=button] { color: #525b42; }
	.capture button[type=submit]:hover { background: #154538; }
	.section-title {
		display: flex;
		align-items: baseline;
		justify-content: space-between;
		gap: .5rem;
		margin: 0 0 1rem;
	}
	.section-title h2 {
		font-family: var(--font-prose);
		font-size: 1.375rem;
		font-weight: 600;
		letter-spacing: -.015em;
	}
	.section-title a {
		display: inline-flex;
		flex-shrink: 0;
		align-items: center;
		gap: .35rem;
		color: var(--accent-ink);
		font-size: .8125rem;
		font-weight: 500;
	}
	.section-title a:hover { text-decoration: underline; }
	@media (max-width: 47.99rem) {
		.capture form { width: 100%; padding: 1.5rem 1rem 1rem; }
		.capture h2 { max-width: 64%; text-wrap: balance; margin-bottom: 1rem; }
	}
</style>

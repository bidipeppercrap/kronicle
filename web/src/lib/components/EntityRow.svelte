<script lang="ts">
	import StatusBadge from '$lib/components/StatusBadge.svelte';
	import TypeIcon from '$lib/components/TypeIcon.svelte';
	import { timeAgo, fullDate } from '$lib/format';
	import { TYPE_LABELS, type Entity } from '$lib/types';

	let {
		entity,
		showType = true,
		compact = false
	}: {
		entity: Pick<Entity, 'slug' | 'type' | 'name' | 'status' | 'summary' | 'updated_at'>;
		showType?: boolean;
		compact?: boolean;
	} = $props();
</script>

<a
	href="/entities/{entity.slug}"
	class="group flex min-w-0 items-center gap-3 px-3 py-2.5 transition-colors hover:bg-inset/65 sm:px-4"
>
	<span class="grid size-9 shrink-0 place-items-center rounded-lg bg-accent-soft text-accent-ink">
		<TypeIcon type={entity.type} class="size-5" />
	</span>
	<span class="min-w-0 flex-1">
		<span class="block truncate font-prose text-[1.0625rem] leading-snug font-semibold text-ink group-hover:text-accent-ink" title={entity.name}>
			{entity.name}
		</span>
		<span class="mt-0.5 flex items-baseline gap-1.5 text-xs text-ink-faint">
			{#if showType}
				{TYPE_LABELS[entity.type]} <span aria-hidden="true">·</span>
			{/if}
			<time datetime={entity.updated_at} title={fullDate(entity.updated_at)}>{timeAgo(entity.updated_at)}</time>
			{#if !compact && entity.summary}
				<span class="hidden sm:inline">·</span>
				<span class="hidden min-w-0 truncate text-ink-muted sm:inline">{entity.summary}</span>
			{/if}
		</span>
		{#if !compact && entity.summary}
			<span class="mt-1 block truncate text-xs text-ink-muted sm:hidden">{entity.summary}</span>
		{/if}
	</span>
	<StatusBadge status={entity.status} />
</a>

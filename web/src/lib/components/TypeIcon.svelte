<script module lang="ts">
	import type { EntityType } from '$lib/types';

	// Solid silhouettes share a 24-unit grid. Inner paths cut out details at small sizes.
	const paths: Record<EntityType, string> = {
		character: 'M12 2a4.75 4.75 0 1 0 0 9.5A4.75 4.75 0 0 0 12 2ZM3 20c0-4.1 4-6.5 9-6.5s9 2.4 9 6.5a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 20Z',
		creature: 'M6.2 5.8a2.4 3.3 -12 1 0 4.7-1 2.4 3.3 -12 1 0-4.7 1Zm6.9-1a2.4 3.3 12 1 0 4.7 1 2.4 3.3 12 1 0-4.7-1ZM1.2 11a2.2 3 -22 1 0 4.1-1.7A2.2 3 -22 1 0 1.2 11Zm17.5-1.7a2.2 3 22 1 0 4.1 1.7 2.2 3 22 1 0-4.1-1.7ZM12 10c-2.6 0-4 2.5-6.3 5.5-2.9 3.8-.6 7 3.1 6 2.2-.6 4.2-.6 6.4 0 3.7 1 6-2.2 3.1-6C16 12.5 14.6 10 12 10Z',
		location: 'M12 1.5a8 8 0 0 0-8 8c0 5 5 10.4 7.2 12.6a1.1 1.1 0 0 0 1.6 0C15 19.9 20 14.5 20 9.5a8 8 0 0 0-8-8Zm0 5a3 3 0 1 1 0 6 3 3 0 0 1 0-6Z',
		faction: 'M12 1.5c2.7 1.8 5.4 2.9 9 3.5v5c0 6-3.4 10-9 12.5C6.4 20 3 16 3 10V5c3.6-.6 6.3-1.7 9-3.5Z',
		lore: 'M4 2h11a4 4 0 0 1 4 4v8H9v3a3 3 0 0 1-3 3V5a3 3 0 0 0-2-3Zm5 4v2h7V6Zm0 4v2h5v-2ZM4 9H1V5a1.5 1.5 0 0 1 3 0Zm7 7h12v1a5 5 0 0 1-5 5H8a5.5 5.5 0 0 0 3-5Z',
		story: 'M1 4c4.2-.7 7.5.1 10 2v15c-2.8-2-6.1-2.7-10-2Zm22 0c-4.2-.7-7.5.1-10 2v15c2.8-2 6.1-2.7 10-2Z',
		chapter: 'M6 2h8v5a2 2 0 0 0 2 2h4v11a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2Zm10 0 4.5 5H16ZM7 12v2h10v-2Zm0 4v2h7v-2Z',
		event: 'M6 4V2h2v2h8V2h2v2h1a3 3 0 0 1 3 3v12a3 3 0 0 1-3 3H5a3 3 0 0 1-3-3V7a3 3 0 0 1 3-3Zm-1.5 6v9.5h15V10ZM7 12h4v4H7Z',
		ability: 'M10 3c1.6 6.6 2.8 8.3 9 10-6.2 1.7-7.4 3.4-9 10-1.6-6.6-2.8-8.3-9-10 6.2-1.7 7.4-3.4 9-10Zm9-2 1.3 3.7L24 6l-3.7 1.3L19 11l-1.3-3.7L14 6l3.7-1.3Z'
	};
</script>

<script lang="ts">
	let { type, class: cls = 'size-4' }: { type: EntityType; class?: string } = $props();
</script>

<svg class={cls} viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
	<path d={paths[type]} fill-rule="evenodd" />
</svg>

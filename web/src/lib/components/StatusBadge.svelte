<script lang="ts">
	import { STATUS_BADGE } from '$lib/entityMeta';
	import { STATUS_LABELS, type Status } from '$lib/types';

	let { status, size = 'sm' }: { status: Status; size?: 'sm' | 'xs' } = $props();
</script>

<span
	class="inline-flex items-center rounded-full gap-1.5 font-medium
	{STATUS_BADGE[status]}
	{size === 'xs' ? 'px-2 py-0.5 text-[.6875rem]' : 'px-2.5 py-1 text-xs'}"
>
	<span class="size-1.5 rounded-full bg-current"></span>
	{STATUS_LABELS[status]}
</span>

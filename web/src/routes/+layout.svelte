<script lang="ts">
	import { afterNavigate } from '$app/navigation';
	import { page } from '$app/state';
	import favicon from '$lib/assets/favicon.svg';
	import AiChatPanel from '$lib/components/AiChatPanel.svelte';
	import CommandPalette from '$lib/components/CommandPalette.svelte';
	import KronicleLogo from '$lib/components/KronicleLogo.svelte';
	import SkyChart from '$lib/components/SkyChart.svelte';
	import { modKey } from '$lib/platform';
	import { toasts } from '$lib/toast.svelte';
	import {
		CalendarRange, DatabaseBackup, HeartPulse, LayoutDashboard, LibraryBig,
		Menu, Moon, PanelLeftClose, PanelLeftOpen, Plus, Search, Settings, Sparkles, Sun, X
	} from '@lucide/svelte';
	import { onMount } from 'svelte';
	import '../app.css';

	let { children } = $props();
	let paletteOpen = $state(false);
	let chatOpen = $state(false);
	let dark = $state(false);
	let narrow = $state(false);
	let drawer: HTMLDialogElement;

	onMount(() => {
		dark = document.documentElement.classList.contains('dark');
		const desktop = matchMedia('(min-width: 64rem)');
		const close = () => drawer.close();
		desktop.addEventListener('change', close);
		return () => desktop.removeEventListener('change', close);
	});

	afterNavigate(() => drawer?.close());

	function toggleTheme() {
		dark = !dark;
		document.documentElement.classList.toggle('dark', dark);
		try {
			localStorage.setItem('kronicle-theme', dark ? 'dark' : 'light');
		} catch { /* The current page still respects the chosen theme. */ }
	}

	function toggleChat() {
		drawer.close();
		chatOpen = !chatOpen;
	}

	const groups = [
		{ title: 'Workspace', links: [
			{ label: 'Dashboard', href: '/', icon: LayoutDashboard },
			{ label: 'Entities', href: '/entities', icon: LibraryBig },
			{ label: 'Timeline', href: '/timeline', icon: CalendarRange },
			{ label: 'Search', href: '/search', icon: Search }
		] },
		{ title: 'Manage', links: [
			{ label: 'Vault health', href: '/health', icon: HeartPulse },
			{ label: 'Backup', href: '/export', icon: DatabaseBackup },
			{ label: 'Settings', href: '/settings', icon: Settings }
		] }
	];

	function isActive(href: string) {
		return page.url.pathname === href || page.url.pathname.startsWith(href + '/');
	}
</script>

<svelte:window onkeydown={(e) => {
	if (e.metaKey || e.ctrlKey) {
		if (e.key.toLowerCase() === 'j') {
			e.preventDefault();
			toggleChat();
		} else if (e.key.toLowerCase() === 'k') drawer.close();
	}
}} />

<svelte:head>
	<link rel="icon" href={favicon} />
</svelte:head>

{#snippet brand()}
	<a href="/" class="flex items-center gap-2.5 text-[1.45rem] font-prose font-semibold tracking-tight text-[#fff7e3]">
		<KronicleLogo class="size-9 text-[#ebc488]" />
		Kronicle
	</a>
{/snippet}

{#snippet sidebar(mobile: boolean)}
	{@const small = !mobile && narrow}
	<div class="flex min-h-full flex-col gap-6 px-4 py-6" class:small>
		<div class="flex h-10 items-center justify-between px-1">
			{#if !small}{@render brand()}{/if}
			{#if mobile}
				<button class="icon-action" aria-label="Close navigation" onclick={() => drawer.close()}><X size={20}/></button>
			{:else}
				<button class="icon-action mx-auto last:mr-0" aria-label={small ? 'Expand sidebar' : 'Collapse sidebar'} onclick={() => (narrow = !narrow)}>
					{#if small}<PanelLeftOpen size={19}/>{:else}<PanelLeftClose size={18}/>{/if}
				</button>
			{/if}
		</div>

		<button class="nav-item quick" title="Jump or capture" aria-label="Jump or capture" onclick={() => { drawer.close(); paletteOpen = true; }}>
			<Search size={17} />
			{#if !small}
				Quick find
				{#if !mobile}<kbd>{modKey}K</kbd>{/if}
			{/if}
		</button>

		{#each groups as group, index}
			<nav aria-label={group.title} class="space-y-1">
				{#if !small}<h2 class="mb-2 pl-3 text-[.655rem] font-semibold tracking-[.16em] text-[#9cafa4] uppercase">{group.title}</h2>{/if}
				{#each group.links as item}
					<a
						class="nav-item" href={item.href} aria-label={item.label} title={small ? item.label : undefined}
						aria-current={isActive(item.href) ? 'page' : undefined}
					>
						<item.icon size={18} />
						{#if !small}{item.label}{/if}
					</a>
				{/each}
				{#if index === 0}
					<button class="nav-item" title="AI chat" aria-label="AI chat" aria-pressed={chatOpen} onclick={toggleChat}>
						<Sparkles size={18} class="text-[#eac587]" />
						{#if !small}
							AI chat
							{#if !mobile}<kbd>{modKey}J</kbd>{/if}
						{/if}
					</button>
				{/if}
			</nav>
		{/each}

		<div class="relative min-h-0 flex-1">
			{#if !small}
				<div class="absolute inset-0 max-h-56 my-auto text-[#d8b078]/60"><SkyChart /></div>
			{/if}
		</div>
		<div class="border-t border-white/15 pt-4">
			<button type="button" onclick={toggleTheme} class="nav-item" aria-label="Toggle theme" title="Switch theme">
				{#if dark}<Sun size={18} />{:else}<Moon size={18} />{/if}
				{#if !small}
					{dark ? 'Light mode' : 'Dark mode'}
					<span class="ml-auto flex h-5 w-8 items-center rounded-full bg-white/15 p-1" class:justify-end={dark}>
						<span class="size-3 rounded-full bg-[#f3e6c8]"></span>
					</span>
				{/if}
			</button>
		</div>
	</div>
{/snippet}

<a href="#main" class="sr-only focus:not-sr-only focus:fixed focus:z-50 focus:bg-surface focus:p-3">Skip to content</a>
<div class="flex min-h-dvh">
	<aside class="rail sticky top-0 hidden h-dvh shrink-0 overflow-y-auto lg:block {narrow ? 'w-20' : 'w-[15.5rem]'}">
		{@render sidebar(false)}
	</aside>
	<div class="flex min-w-0 flex-1 flex-col">
		<header class="rail sticky top-0 z-30 flex h-[60px] items-center gap-1 px-2 lg:hidden">
			<button class="icon-action" onclick={() => drawer.showModal()} aria-label="Open navigation"><Menu size={21}/></button>
			{@render brand()}
			<div class="ml-auto flex">
				{#if !['/', '/entities', '/entities/new'].includes(page.url.pathname)}
					<a class="icon-action" href="/entities/new" aria-label="New entity"><Plus size={21}/></a>
				{/if}
				<button class="icon-action" onclick={() => paletteOpen = true} aria-label="Quick find"><Search size={19}/></button>
				<button class="icon-action text-[#eac587]" onclick={toggleChat} aria-label="AI chat"><Sparkles size={19}/></button>
			</div>
		</header>
		<main id="main" class="min-w-0 flex-1">
			{@render children()}
		</main>
	</div>
</div>
<dialog bind:this={drawer} class="rail fixed inset-y-0 left-0 m-0 h-dvh max-h-dvh w-[min(18rem,90vw)] overflow-auto backdrop:bg-black/40" aria-label="Navigation" closedby="any">
	{@render sidebar(true)}
</dialog>

<CommandPalette bind:open={paletteOpen} />
<AiChatPanel bind:open={chatOpen} />

<div role="status" class="pointer-events-none fixed right-4 bottom-4 z-50 flex max-w-[min(24rem,90vw)] flex-col gap-2">
	{#each toasts as t (t.id)}
		<div class="pointer-events-auto animate-rise rounded-lg border bg-surface px-4 py-3 text-sm shadow-lg wrap-anywhere
			{t.kind === 'err' ? 'border-status-rejected/40 text-status-rejected' : 'border-line text-ink'}">
			{#if t.href}<a href={t.href} class="text-accent-ink hover:underline">{t.text}</a>{:else}{t.text}{/if}
		</div>
	{/each}
</div>

<style>
	.rail {
		background: #17362f;
		color: #d3e0d9;
		--accent: #ebc488;
		scrollbar-width: thin;
	}
	:global(html:has(dialog.rail[open])) { overflow: hidden; }
	.icon-action {
		display: grid;
		place-content: center;
		min-width: 2rem;
		height: 2.25rem;
		border-radius: .5rem;
		color: #c4d2ca;
	}
	.icon-action:hover, .nav-item:hover { color: #fff9ea; background: #ffffff10; }
	.nav-item {
		display: flex;
		align-items: center;
		gap: .8rem;
		width: 100%;
		padding: .65rem .8rem;
		min-height: 2.625rem;
		border-radius: .5rem;
		font-size: .89rem;
		font-weight: 460;
		transition: background 150ms, color 150ms;
	}
	.nav-item[aria-current], .nav-item[aria-pressed=true] {
		background: #33554a;
		color: #fff5da;
		font-weight: 590;
	}
	.nav-item[aria-current] :global(svg) { color: #f4cf8c; }
	.nav-item :global(svg) { stroke-width: 1.75; }
	.quick { background: #ffffff08; border: 1px solid #ffffff2b; color: #c5d4cb; }
	kbd {
		margin-left: auto;
		font-size: .68rem;
		font-family: var(--font-ui);
		color: #c0cdc4;
		border: 1px solid #ffffff30;
		border-radius: .3rem;
		padding: .08rem .32rem;
	}
	.small .nav-item { justify-content: center; padding-inline: .25rem; }
	@media (max-width: 63.99rem) {
		.icon-action { width: 2.55rem; height: 2.75rem; }
		header :global(a[href="/"]) { font-size: 1.15rem; gap: .3rem; }
		header :global(a[href="/"] svg) { width: 1.65rem; }
	}
</style>

<script lang="ts">
	import { untrack } from 'svelte';
	import { toast } from '$lib/toast.svelte';
	import type { AiSettings } from '$lib/types';
	import { KeyRound, LoaderCircle, Sparkles, Trash2 } from '@lucide/svelte';
	import type { PageData } from './$types';

	let { data }: { data: PageData } = $props();

	const initial = untrack(() => data.ai);
	let ai = $state<AiSettings>(initial);
	let apiKey = $state('');
	let apiUrl = $state(initial.api_url ?? '');
	let model = $state(initial.model ?? '');
	let saving = $state(false);

	async function save(body: Record<string, string>): Promise<boolean> {
		saving = true;
		try {
			const res = await fetch('/api/settings/ai', {
				method: 'PUT',
				headers: { 'Content-Type': 'application/json' },
				body: JSON.stringify(body)
			});
			const json = (await res.json().catch(() => null)) as
				| (AiSettings & { error?: string })
				| null;
			if (!res.ok) throw new Error(json?.error ?? `Save failed (${res.status})`);
			ai = json as AiSettings;
			apiUrl = ai.api_url ?? '';
			model = ai.model ?? '';
			toast('AI settings saved');
			return true;
		} catch (err) {
			toast(err instanceof Error ? err.message : 'Save failed', 'err');
			return false;
		} finally {
			saving = false;
		}
	}

	async function submit(e: Event) {
		e.preventDefault();
		const body: Record<string, string> = { api_url: apiUrl.trim(), model: model.trim() };
		// Blank key field means "leave the stored key alone", not "clear it" —
		// the field never echoes the saved key back, so it is usually blank.
		if (apiKey.trim()) body.api_key = apiKey.trim();
		if (await save(body)) apiKey = '';
	}

	async function clearKey() {
		if (!window.confirm('Remove the saved API key for this vault on all devices?')) return;
		if (await save({ api_key: '' })) apiKey = '';
	}
</script>

<svelte:head>
	<title>Settings · Kronicle</title>
</svelte:head>

<div class="page-shell max-w-4xl">
	<h1 class="page-title mb-3">Settings</h1>
	<p class="mb-8 text-sm text-ink-muted">AI settings apply to every device connected to this vault.</p>

	<section>
		<div class="mb-4 flex items-center gap-2">
			<Sparkles class="size-4 text-accent-ink" />
			<h2 class="font-prose text-lg font-semibold text-ink">AI provider</h2>

		</div>

		<form onsubmit={submit} class="flex flex-col gap-5 rounded-xl border border-line bg-surface p-5 sm:p-7">
			<div>
				<label
					for="ai-key"
					class="eyebrow mb-2 block"
				>
					API key
				</label>
				<div class="flex items-center gap-2">
					<input
						id="ai-key"
						type="password"
						bind:value={apiKey}
						placeholder={ai.api_key_set ? `saved (${ai.api_key_hint})` : 'sk-…'}
						autocomplete="off"
						class="min-w-0 flex-1 rounded-lg border border-line bg-paper px-2.5 py-2 font-mono text-sm text-ink outline-none placeholder:font-sans placeholder:text-ink-faint focus:border-accent"
					/>
					{#if ai.api_key_source === 'settings'}
						<button
							type="button"
							onclick={clearKey}
							disabled={saving}
							class="flex shrink-0 items-center gap-1.5 rounded-lg px-2.5 py-2 text-xs text-ink-muted transition-colors hover:bg-inset hover:text-status-rejected disabled:opacity-40"
						>
							<Trash2 class="size-3.5" /> Clear
						</button>
					{/if}
				</div>
				<p class="mt-2 text-xs leading-relaxed text-ink-muted">
					<KeyRound class="mr-1 inline size-3" />
					{#if ai.api_key_source === 'settings'}
						A key is saved here{ai.api_key_hint ? ` (${ai.api_key_hint})` : ''}. Paste a new one to
						replace it. Only the hint will be visible after saving.
					{:else if ai.api_key_source === 'env'}
						Currently using the Worker's <code class="font-mono">DEEPSEEK_API_KEY</code> env var.
						Saving a key here overrides it.
					{:else}
						No key configured yet. Add one to use AI chat.
					{/if}
				</p>
			</div>

			<div class="grid gap-4 sm:grid-cols-2">
				<div>
					<label
						for="ai-url"
						class="eyebrow mb-2 block"
					>
						API URL
					</label>
					<input
						id="ai-url"
						type="url"
						bind:value={apiUrl}
						placeholder="https://api.deepseek.com"
						class="w-full rounded-lg border border-line bg-paper px-2.5 py-2 font-mono text-sm text-ink outline-none placeholder:text-ink-faint focus:border-accent"
					/>
				</div>
				<div>
					<label
						for="ai-model"
						class="eyebrow mb-2 block"
					>
						Model
					</label>
					<input
						id="ai-model"
						bind:value={model}
						placeholder="deepseek-chat"
						class="w-full rounded-lg border border-line bg-paper px-2.5 py-2 font-mono text-sm text-ink outline-none placeholder:text-ink-faint focus:border-accent"
					/>
				</div>
			</div>
			<p class="text-xs text-ink-faint">
				Use a trusted OpenAI-compatible endpoint. Include the version if required, as in
				<code class="font-mono">https://api.openai.com/v1</code>. Kronicle adds
				<code class="font-mono">/chat/completions</code>. Leave the URL and model blank to use the server defaults.
			</p>

			<div class="flex justify-end">
				<button
					type="submit"
					disabled={saving}
					class="primary-action"
				>
					{#if saving}<LoaderCircle class="size-3.5 animate-spin" />{/if}
					Save settings
				</button>
			</div>
		</form>
	</section>
</div>

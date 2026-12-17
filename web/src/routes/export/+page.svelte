<script lang="ts">
	import { invalidateAll } from '$app/navigation';
	import { toast } from '$lib/toast.svelte';
	import { Download, FileArchive, LoaderCircle, TriangleAlert, Upload } from '@lucide/svelte';

	let file = $state<File | null>(null);
	let replace = $state(false);
	let confirmation = $state('');
	let importing = $state(false);
	let exporting = $state(false);
	let downloadError = $state('');
	let importError = $state('');
	let fileInput: HTMLInputElement;
	const ready = $derived(file && !importing && !exporting && (!replace || confirmation === 'REPLACE'));

	function resetConsent() {
		replace = false;
		confirmation = '';
		importError = '';
	}

	async function download() {
		downloadError = '';
		exporting = true;
		try {
			const res = await fetch('/api/export');
			if (!res.ok || !res.headers.get('content-type')?.includes('application/zip')) {
				const body = await res.json().catch(() => null);
				throw new Error(body?.error ?? 'Backup failed. Please try again.');
			}
			const archive = await res.blob();
			if (!archive.size) throw new Error('The server returned an empty file.');
			const url = URL.createObjectURL(archive);
			const link = document.createElement('a');
			link.href = url;
			link.download = `kronicle-backup-${new Date().toISOString().slice(0, 10)}.zip`;
			link.click();
			setTimeout(() => URL.revokeObjectURL(url), 60000);
		} catch (err) {
			downloadError = err instanceof Error ? err.message : 'Could not download your vault.';
		} finally {
			exporting = false;
		}
	}

	async function runImport(e: Event) {
		e.preventDefault();
		if (!file || !ready) return;
		importing = true;
		importError = '';
		try {
			const res = await fetch(`/api/import?replace=${replace}`, { method: 'POST', body: file });
			const json = (await res.json().catch(() => null)) as
				| { imported?: Record<string, number>; error?: string }
				| null;
			if (res.status === 409 && !replace) {
				throw new Error('Your vault already has entries. Restore into an empty vault or explicitly replace the existing one.');
			}
			if (!res.ok || !json?.imported) throw new Error(json?.error ?? `Import failed (${res.status})`);
			const c = json.imported;
			toast(`Restored ${c.entities} entities, ${c.relationships} relationships and ${c.media} media files.`);
			file = null;
			fileInput.value = '';
			resetConsent();
			await invalidateAll();
		} catch (err) {
			importError = err instanceof Error ? err.message : 'Import failed';
		} finally {
			importing = false;
			confirmation = '';
		}
	}
</script>

<svelte:head><title>Backup · Kronicle</title></svelte:head>

<div class="page-shell max-w-4xl">
	<h1 class="page-title mb-3">Backup &amp; restore</h1>
	<p class="mb-8 text-sm text-ink-muted">Keep a portable copy of your vault or restore it from a Kronicle backup.</p>
	<section class="mb-6 rounded-xl border border-line bg-surface p-5 sm:p-7">
		<h2 class="mb-3 flex items-center gap-2 font-prose text-xl font-medium">
			<FileArchive size={20} class="text-accent-ink"/> Back up your vault
		</h2>
		<p class="mb-5 text-sm leading-relaxed text-ink-muted">
			The ZIP includes Markdown files, media, relationships, revision history and a
			<code class="font-mono text-xs">kronicle.json</code> manifest. Your AI provider key stays out of the backup.
		</p>
		<button class="primary-action" disabled={importing || exporting} onclick={download}>
			{#if exporting}<LoaderCircle size={16} class="animate-spin" /> Preparing backup…
			{:else}<Download size={16} /> Download backup{/if}
		</button>
		{#if downloadError}<p class="mt-3 text-sm text-status-rejected" role="alert">{downloadError}</p>{/if}
	</section>
	<form onsubmit={runImport} class="flex flex-col gap-5 rounded-xl border border-line bg-surface p-5 sm:p-7">
		<div>
			<h2 class="mb-3 flex items-center gap-2 font-prose text-xl font-medium">
				<Upload size={20} class="text-accent-ink"/> Restore a backup
			</h2>
			<p class="text-sm leading-relaxed text-ink-muted">
				Choose a trusted Kronicle ZIP. By default, you can restore only into an empty vault.
			</p>
		</div>
		<input
			bind:this={fileInput}
			type="file"
			required
			accept=".zip,application/zip"
			aria-label="Backup ZIP"
			disabled={importing}
			onchange={() => { resetConsent(); file = fileInput.files?.[0] ?? null; }}
			class="w-full rounded-lg border border-dashed border-line bg-paper p-3 text-sm text-ink-muted file:mr-3 file:rounded-lg file:border file:border-line file:bg-surface file:px-3 file:py-2 file:font-medium file:text-ink hover:file:border-accent"
		/>
		<label class="flex items-center gap-2.5 text-sm font-medium">
			<input type="checkbox" bind:checked={replace} disabled={!file || importing}
				onchange={() => confirmation = ''} class="size-4" />
			Replace existing vault
		</label>
		{#if replace}
			<div class="rounded-xl border border-status-rejected/40 bg-status-rejected/5 p-4 text-sm">
				<h3 class="mb-2 flex items-center gap-2 font-semibold text-status-rejected">
					<TriangleAlert size={17}/> This cannot be undone
				</h3>
				<p class="mb-4 leading-relaxed">
					Restoring <strong>{file?.name}</strong> replaces your current entities, relationships, revisions and media.
					Download a current backup first. Close other editors to prevent conflicting saves.
				</p>
				<label class="block">
					Type <strong>REPLACE</strong> to confirm
					<input type="text" required autocomplete="off" spellcheck="false" disabled={importing} bind:value={confirmation} class="mt-2 block w-full rounded-lg border border-line bg-surface px-3 py-2" />
				</label>
			</div>
		{/if}
		{#if importError}<p role="alert" class="text-sm text-status-rejected">{importError}</p>{/if}
		<button type="submit" disabled={!ready} class="primary-action self-start {replace ? 'bg-status-rejected' : ''}">
			{#if importing}<LoaderCircle size={16} class="animate-spin" /> Restoring…
			{:else if replace}Replace vault from backup
			{:else}Restore from backup{/if}
		</button>
	</form>
</div>

<script lang="ts">
	import { beforeNavigate, goto } from '$app/navigation';
	import { editorBridge } from '$lib/editorBridge.svelte';
	import EntityPicker, { type PickedEntity } from '$lib/components/EntityPicker.svelte';
	import MarkdownEditor from '$lib/components/MarkdownEditor.svelte';
	import RevisionHistory from '$lib/components/RevisionHistory.svelte';
	import TagInput from '$lib/components/TagInput.svelte';
	import TypeIcon from '$lib/components/TypeIcon.svelte';
	import { CONTENT_TEMPLATES, METADATA_SUGGESTIONS, STATUS_DOT } from '$lib/entityMeta';
	import { fullDate, timeAgo, wordCount } from '$lib/format';
	import { modKey } from '$lib/platform';
	import { renderMarkdown } from '$lib/markdown';
	import { toast } from '$lib/toast.svelte';
	import {
		ENTITY_TYPES,
		MEDIA_TYPES,
		RELATIONSHIP_INVERSE_LABELS,
		RELATIONSHIP_LABELS,
		RELATIONSHIP_TYPES,
		STATUSES,
		STATUS_LABELS,
		TYPE_LABELS,
		type Entity,
		type EntityType,
		type Media,
		type MediaType,
		type Relationship,
		type RelationshipType,
		type Status
	} from '$lib/types';
	import {
		ArrowLeft,
		ArrowRightLeft,
		Check,
		CircleAlert,
		Eye,
		History,
		ImagePlus,
		LoaderCircle,
		PanelRight,
		PenLine,
		Plus,
		Trash2,
		X
	} from '@lucide/svelte';
	import { AlertDialog } from 'bits-ui';
	import { onMount, tick, untrack } from 'svelte';
	import { MediaQuery } from 'svelte/reactivity';
	import { fromRows, toRows } from './metadata';
	import type { PageData } from './$types';

	let { data }: { data: PageData } = $props();

	// The page keys this component by ID + slug. Refetches of the same entity
	// must not reinitialize a live editing buffer.
	const { entity, refs: initialRefs } = untrack(() => data);
	const backupKey = `kronicle-draft-${entity.id}`;

	let name = $state(entity.name);
	let summary = $state(entity.summary);
	let content = $state(entity.content);
	let status = $state<Status>(entity.status);
	let type = $state<EntityType>(entity.type);
	const parent = entity.parent_id ? initialRefs[entity.parent_id] : null;
	let parentSel = $state<PickedEntity | null>(parent ? { ...parent } : null);
	// A failed lookup does not mean the user cleared the parent.
	const unresolvedParent = parent ? null : entity.parent_id;

	function readTags(value: unknown): string[] {
		return Array.isArray(value) ? value.filter((t): t is string => typeof t === 'string') : [];
	}

	let tags = $state(readTags(entity.metadata.tags));
	let metaRows = $state(toRows(entity.metadata));
	const metadata = $derived(fromRows(metaRows, tags, entity.metadata.tags));
	let relationships = $state<Relationship[]>([...entity.relationships]);
	let refs = $state({ ...initialRefs });

	const wide = new MediaQuery('(min-width: 64rem)');
	let detailsOpen = $derived(wide.current);
	let peeking = $state(false);
	let editor = $state<{ focus: () => void }>();

	async function showManuscript(preview: boolean) {
		peeking = preview;
		if (!wide.current) detailsOpen = false;
		if (!peeking) {
			await tick();
			editor?.focus();
		}
	}

	// A restored revision arrives already saved server-side.
	let restoring = $state(false);
	function handleRestored(updated: Entity) {
		content = updated.content;
		lastSaved = { ...lastSaved, content: updated.content };
		savedAt = updated.updated_at;
	}

	interface Snapshot {
		name: string;
		summary: string;
		content: string;
		status: Status;
		type: EntityType;
		parent_id: string | null;
		metadata: string;
	}

	const snapshot = $derived<Snapshot>({
		name: name.trim(),
		summary,
		content,
		status,
		type,
		parent_id: parentSel?.id ?? unresolvedParent,
		metadata: metadata.json
	});

	// Compare like with like. Raw JSON key order and form representations
	// can differ even when nothing was edited.
	let lastSaved = $state<Snapshot>(untrack(() => snapshot));
	let savedAt = $state(entity.updated_at);
	let saveTimer: ReturnType<typeof setTimeout> | undefined;
	let inFlight: Promise<boolean> | null = null;
	let saving = $state(false);
	let saveError = $state('');
	const invalid = $derived(!snapshot.name ? 'Name required' : metadata.error);
	const dirty = $derived(!snapshotsEqual(snapshot, lastSaved) || !!metadata.error);

	function snapshotsEqual(a: Snapshot, b: Snapshot): boolean {
		return (
			a.name === b.name &&
			a.summary === b.summary &&
			a.content === b.content &&
			a.status === b.status &&
			a.type === b.type &&
			a.parent_id === b.parent_id &&
			a.metadata === b.metadata
		);
	}

	// Serialize writes. A slow autosave must never arrive after a newer save.
	async function save(): Promise<boolean> {
		clearTimeout(saveTimer);
		if (inFlight) return (await inFlight) && save();
		if (!dirty) return true;
		if (invalid || restoring || renaming || deleting || backup) return false;
		saving = true;
		saveError = '';
		inFlight = persist(snapshot);
		try {
			return await inFlight;
		} finally {
			inFlight = null;
			saving = false;
			if (!dirty) clearDraft();
		}
	}

	async function persist(snap: Snapshot): Promise<boolean> {
		// Partial PUT: only what changed (DESIGN.md decision 25).
		const payload: Record<string, unknown> = {};
		if (snap.name !== lastSaved.name) payload.name = snap.name;
		if (snap.summary !== lastSaved.summary) payload.summary = snap.summary;
		if (snap.content !== lastSaved.content) payload.content = snap.content;
		if (snap.status !== lastSaved.status) payload.status = snap.status;
		if (snap.type !== lastSaved.type) payload.type = snap.type;
		if (snap.parent_id !== lastSaved.parent_id) payload.parent_id = snap.parent_id;
		if (snap.metadata !== lastSaved.metadata) payload.metadata = JSON.parse(snap.metadata);

		try {
			const res = await fetch(`/api/entities/${entity.id}`, {
				method: 'PUT',
				headers: { 'Content-Type': 'application/json' },
				body: JSON.stringify(payload)
			});
			if (!res.ok) {
				const body = (await res.json().catch(() => null)) as { error?: string } | null;
				throw new Error(body?.error ?? `Save failed (${res.status})`);
			}
			const updated = (await res.json()) as Entity;
			lastSaved = snap;
			savedAt = updated.updated_at;
			return true;
		} catch (e) {
			saveError = e instanceof Error ? e.message : 'Save failed';
			toast(saveError, 'err');
			return false;
		}
	}

	// Only clear a draft written by this editor, never another tab's newer
	// write. Browser storage is best effort and must not break remote saves.
	type Backup = Pick<Snapshot, 'content' | 'name' | 'summary'> & { at: number };
	let backup = $state<Backup | null>(null);
	let localDraft: string | null = null;

	function clearDraft() {
		try {
			if (localDraft !== null && localStorage.getItem(backupKey) === localDraft) {
				localStorage.removeItem(backupKey);
			}
		} catch {
			// Storage may be unavailable.
		}
		localDraft = null;
	}

	onMount(() => {
		try {
			const raw = localStorage.getItem(backupKey);
			if (!raw) return;
			const parsed: Backup = JSON.parse(raw);
			if (typeof parsed.content !== 'string' || typeof parsed.name !== 'string' ||
				typeof parsed.summary !== 'string' || !Number.isFinite(new Date(parsed.at).getTime())) return;
			if (parsed.content !== content || parsed.name !== name.trim() || parsed.summary !== summary) {
				localDraft = raw;
				backup = parsed;
			}
		} catch {
			// Ignore unavailable storage or malformed backups.
		}
	});

	function restoreBackup() {
		if (!backup) return;
		content = backup.content;
		name = backup.name || name;
		summary = backup.summary;
		backup = null;
	}

	function discardBackup() {
		clearDraft();
		backup = null;
	}

	$effect(() => {
		if (backup) return;
		const snap = snapshot;
		saveError = '';
		if (snapshotsEqual(snap, lastSaved) && !inFlight) {
			clearDraft();
			return;
		}
		try {
			localDraft = JSON.stringify({
				content: snap.content, name: snap.name, summary: snap.summary, at: Date.now()
			});
			localStorage.setItem(backupKey, localDraft);
		} catch {
			// The remote save can still proceed.
		}
		if (invalid || !dirty) return;
		saveTimer = setTimeout(save, 2000);
		return () => clearTimeout(saveTimer);
	});

	// Finish saving before loading the next page, including browser Back.
	// A cancelled or failed save leaves the buffer open for recovery.
	let leaving = false;
	beforeNavigate(({ cancel, to, type, delta, willUnload }) => {
		if (deleted) return;
		if (renaming || restoring || deleting) {
			cancel();
			return;
		}
		if (!dirty && !saving) return;
		if (willUnload || !to) {
			cancel();
			return;
		}
		if ((invalid || saveError) && !saving) {
			if (!window.confirm('Leave without saving your changes?')) cancel();
			return;
		}
		cancel();
		if (leaving) return;
		leaving = true;
		void save().then((ok) => {
			leaving = false;
			if (!ok || dirty) return;
			if (type === 'popstate' && delta) window.history.go(delta);
			else void goto(to.url, { invalidateAll: true });
		});
	});

	// ——— Slug rename (server rewrites wikilinks atomically) ———
	let slugDraft = $state(entity.slug);
	let renaming = $state(false);

	async function renameSlug() {
		const next = slugDraft.trim();
		if (!next || next === entity.slug || dirty || saving || renaming) return;
		renaming = true;
		try {
			const res = await fetch(`/api/entities/${entity.id}`, {
				method: 'PUT',
				headers: { 'Content-Type': 'application/json' },
				body: JSON.stringify({ slug: next })
			});
			if (!res.ok) {
				const body = (await res.json().catch(() => null)) as { error?: string } | null;
				throw new Error(body?.error ?? 'Rename failed');
			}
			toast(`Renamed to [[${next}]] — wikilinks rewritten`);
			renaming = false;
			await goto(`/entities/${next}/edit`, { replaceState: true, invalidateAll: true });
		} catch (e) {
			toast(e instanceof Error ? e.message : 'Rename failed', 'err');
		} finally {
			renaming = false;
		}
	}

	// ——— Relationships ———
	let relType = $state<RelationshipType>('related_to');
	let relTarget = $state<PickedEntity | null>(null);
	let relLabel = $state('');
	let relOutgoing = $state(true);
	let relBusy = $state(false);

	async function addRelationship() {
		if (!relTarget || relBusy) return;
		relBusy = true;
		try {
			const res = await fetch('/api/relationships', {
				method: 'POST',
				headers: { 'Content-Type': 'application/json' },
				body: JSON.stringify({
					source_id: relOutgoing ? entity.id : relTarget.id,
					target_id: relOutgoing ? relTarget.id : entity.id,
					type: relType,
					label: relLabel.trim() || null
				})
			});
			const body = (await res.json().catch(() => null)) as
				| (Relationship & { error?: string })
				| null;
			if (!res.ok || !body) throw new Error(body?.error ?? 'Could not add relationship');
			relationships.push(body);
			refs[relTarget.id] = { ...relTarget, status: 'draft' };
			relTarget = null;
			relLabel = '';
		} catch (e) {
			toast(e instanceof Error ? e.message : 'Could not add relationship', 'err');
		} finally {
			relBusy = false;
		}
	}

	function relParts(rel: Relationship) {
		const outgoing = rel.source_id === entity.id;
		const otherId = outgoing ? rel.target_id : rel.source_id;
		return {
			verb: outgoing ? RELATIONSHIP_LABELS[rel.type] : RELATIONSHIP_INVERSE_LABELS[rel.type],
			other: refs[otherId] ?? null,
			label: rel.label
		};
	}

	// ——— Media ———
	let mediaItems = $state<Media[]>([...entity.media]);
	let mediaType = $state<MediaType>('portrait');
	let uploading = $state(false);
	let fileInput = $state<HTMLInputElement | null>(null);

	async function uploadMedia(e: Event) {
		const input = e.currentTarget as HTMLInputElement;
		const file = input.files?.[0];
		if (!file || uploading) return;
		uploading = true;
		try {
			const form = new FormData();
			form.append('file', file);
			form.append('entity_id', entity.id);
			form.append('media_type', mediaType);
			const res = await fetch('/api/media', { method: 'POST', body: form });
			const body = (await res.json().catch(() => null)) as (Media & { error?: string }) | null;
			if (!res.ok || !body) throw new Error(body?.error ?? `Upload failed (${res.status})`);
			mediaItems.push(body);
			toast(`Uploaded ${mediaType}`);
		} catch (err) {
			toast(err instanceof Error ? err.message : 'Upload failed', 'err');
		} finally {
			uploading = false;
			input.value = '';
		}
	}

	// Confirm all irreversible operations, even when initiated on a touch screen.
	type Removal = {
		kind: 'entities' | 'relationships' | 'media';
		id: string;
		label: string;
	};
	let removal = $state<Removal | null>(null);
	let deleting = $state(false);
	let deleted = false;

	async function confirmRemoval() {
		if (!removal || deleting) return;
		const { kind, id } = removal;
		if (kind === 'entities' && (dirty || saving)) return;
		deleting = true;
		try {
			const res = await fetch(`/api/${kind}/${id}`, { method: 'DELETE' });
			if (!res.ok && !(kind !== 'entities' && res.status === 404)) {
				const body = (await res.json().catch(() => null)) as { error?: string } | null;
				throw new Error(body?.error ?? 'Could not delete this item');
			}
			removal = null;
			if (kind === 'entities') {
				deleted = true;
				clearDraft();
				toast(`Deleted “${name}”`);
				await goto('/entities', { invalidateAll: true });
			} else if (kind === 'media') {
				mediaItems = mediaItems.filter((m) => m.id !== id);
			} else {
				relationships = relationships.filter((r) => r.id !== id);
			}
		} catch (e) {
			toast(e instanceof Error ? e.message : 'Delete failed', 'err');
		} finally {
			deleting = false;
		}
	}

	const words = $derived(wordCount(content));
	const suggestions = $derived(
		METADATA_SUGGESTIONS[type].filter((k) => !metaRows.some((r) => r.key === k))
	);

	// ——— AI chat ———
	/**
	 * Applied update_entity proposals for this entity merge into the open
	 * buffer and ride the normal autosave — a direct PUT would race it.
	 */
	function applyAiUpdate(fields: Record<string, unknown>) {
		if (typeof fields.name === 'string') name = fields.name;
		if (typeof fields.summary === 'string') summary = fields.summary;
		if (typeof fields.content === 'string') content = fields.content;
		if (fields.metadata && typeof fields.metadata === 'object') {
			const meta = fields.metadata as Record<string, unknown>;
			tags = readTags(meta.tags);
			metaRows = toRows(meta);
		}
	}

	// The chat panel lives in the app shell now (DESIGN.md, route-aware chat).
	// Publish this editor's buffer and apply hook so a chat edit to the open
	// entity merges in instead of clobbering unsaved prose with a PUT.
	onMount(() => {
		editorBridge.open(entity.id, applyAiUpdate);
		return () => editorBridge.close(entity.id);
	});
	$effect(() => {
		editorBridge.setCurrent({ content, summary });
	});
</script>

<svelte:head>
	<title>Editing {name || entity.name} · Kronicle</title>
</svelte:head>

<svelte:window
	onkeydown={(e) => {
		if (e.defaultPrevented || !(e.ctrlKey || e.metaKey)) return;
		if (e.key === 'e') {
			e.preventDefault();
			showManuscript(!peeking);
		} else if (e.key === 's') {
			e.preventDefault();
			save();
		}
	}}
/>

<div class="flex h-[calc(100dvh-60px)] min-h-64 flex-col lg:h-dvh">
	<header class="flex items-center gap-2 px-3 pt-3 pb-2 sm:gap-3 sm:px-6 sm:pt-5 sm:pb-3">
		<a
			href="/entities/{entity.slug}"
			class="rounded-lg p-2 text-ink-muted transition-colors hover:bg-inset hover:text-ink"
			aria-label="Back to page"
			title="Back to page"
		>
			<ArrowLeft class="size-4.5" />
		</a>
		<input
			bind:value={name}
			aria-label="Entity name"
			aria-invalid={!name.trim()}
			disabled={!!backup || renaming}
			placeholder="Name"
			class="min-w-0 flex-1 border-b border-transparent bg-transparent pb-1 font-prose text-lg font-semibold tracking-tight text-ink outline-none placeholder:text-ink-faint hover:border-line focus:border-accent sm:text-2xl"
		/>
		<span role="status" class="flex shrink-0 items-center gap-1.5 text-xs text-ink-muted">
			{#if saving}
				<LoaderCircle class="size-3.5 animate-spin" /> Saving
			{:else if dirty && (invalid || saveError)}
				<CircleAlert class="size-4 text-status-rejected" />
				<span class="text-status-rejected">{!name.trim() ? 'Name required' : 'Unsaved'}</span>
			{:else if dirty}
				<span class="size-1.5 rounded-full bg-status-stub"></span> Unsaved
			{:else}
				<Check class="size-4 text-status-canon" />
				<span title={fullDate(savedAt)}>Saved<span class="ml-1 hidden sm:inline">{timeAgo(savedAt)}</span></span>
			{/if}
		</span>
		<button
			type="button"
			onclick={save}
			disabled={!!backup || !!invalid || saving || renaming}
			title="Save ({modKey}S)"
			class="shrink-0 rounded-lg bg-accent px-4 py-2 text-sm font-medium text-paper transition-opacity hover:opacity-90 disabled:opacity-50"
		>
			Save
		</button>
	</header>
	<div class="flex items-center gap-2 border-b border-line px-3 pb-3 sm:px-6">
		<div class="flex gap-0.5 rounded-lg border border-line bg-inset/60 p-0.5">
			{#each [false, true] as preview (preview)}
				{@const active = peeking === preview && (wide.current || !detailsOpen)}
				<button
					type="button"
					onclick={() => showManuscript(preview)}
					aria-pressed={active}
					title="{preview ? 'Preview Markdown' : 'Write'} ({modKey}E)"
					class="flex items-center gap-1.5 rounded-md px-2.5 py-1.5 text-xs font-medium transition-colors sm:text-sm
					{active ? 'bg-surface text-accent-ink' : 'text-ink-muted hover:text-ink'}"
				>
					{#if preview}
						<Eye class="size-4" /> Preview
					{:else}
						<PenLine class="size-4" /> Write
					{/if}
				</button>
			{/each}
		</div>
		<span class="ml-2 hidden text-xs text-ink-muted tabular-nums min-[410px]:inline">
			{words.toLocaleString()} {words === 1 ? 'word' : 'words'}
		</span>
		<button
			type="button"
			aria-controls="entity-details"
			aria-expanded={detailsOpen}
			onclick={() => (detailsOpen = !detailsOpen)}
			class="ml-auto flex items-center gap-1.5 rounded-lg border px-2.5 py-2 text-xs font-medium transition-colors sm:text-sm
			{detailsOpen ? 'border-accent/20 bg-accent-soft text-accent-ink' : 'border-line text-ink-muted hover:text-ink'}"
		>
			<PanelRight class="size-4" /> Details
		</button>
	</div>

	{#if dirty && (metadata.error || saveError)}
		<p role="alert" class="border-b border-line bg-status-rejected/10 px-4 py-2 text-sm text-status-rejected">
			{metadata.error || saveError}
		</p>
	{/if}

	{#if backup}
		<div
			class="flex flex-wrap items-center gap-3 border-b border-status-stub/40 bg-accent-soft px-4 py-2.5 text-sm text-ink"
		>
			<History class="size-4 shrink-0 text-status-stub" />
			<span class="min-w-0 flex-1">
				An unsaved local backup from {timeAgo(new Date(backup.at).toISOString())} differs from this
				page.
			</span>
			<button
				type="button"
				onclick={restoreBackup}
				class="rounded-lg border border-line bg-surface px-2.5 py-1 text-xs font-medium hover:border-accent"
			>
				Restore it
			</button>
			<button
				type="button"
				onclick={discardBackup}
				class="rounded-lg px-2.5 py-1 text-xs text-ink-muted hover:text-ink"
			>
				Discard
			</button>
		</div>
	{/if}

	<div class="flex min-h-0 flex-1" inert={!!backup || renaming}>
		<!-- Switching panes keeps CodeMirror's history, selection and scroll position. -->
		<div class="min-w-0 flex-1 flex-col bg-surface {detailsOpen ? 'hidden lg:flex' : 'flex'}">
			<div class="min-h-0 flex-1" class:hidden={peeking}>
				<MarkdownEditor
					bind:this={editor}
					bind:value={content}
					placeholder="Draft in Markdown. Type [[ to link an entity."
					onsave={save}
				/>
			</div>
			{#if peeking}
				<div class="flex-1 overflow-y-auto px-4 py-6 sm:px-6">
					{#if content.trim()}
						<div class="prose-book animate-rise mx-auto">
							{@html renderMarkdown(content)}
						</div>
					{:else}
						<p class="text-center text-sm text-ink-muted">Nothing to preview yet.</p>
					{/if}
				</div>
			{/if}
			{#if !peeking && !content.trim() && CONTENT_TEMPLATES[type]}
				<div class="px-6 pb-5 text-center">
					<button
						type="button"
						onclick={() => {
							content = CONTENT_TEMPLATES[type];
							editor?.focus();
						}}
						class="rounded-full border border-dashed border-line px-3 py-1 text-xs text-ink-faint transition-colors hover:border-accent hover:text-accent-ink"
					>
						+ Start from the {TYPE_LABELS[type].toLowerCase()} template
					</button>
				</div>
			{/if}
		</div>

		<aside
			id="entity-details"
			aria-label="Entity details"
			class="w-full shrink-0 overflow-y-auto border-line px-5 py-6 wrap-anywhere lg:w-80 lg:border-l xl:w-[21rem]"
			class:hidden={!detailsOpen}
		>
			<div class="flex flex-col gap-6 text-sm">
				<section>
					<h3 class="mb-2 text-xs font-semibold text-ink-muted">
						Summary
					</h3>
					<textarea
						bind:value={summary}
						aria-label="Summary"
						rows="3"
						placeholder="One or two sentences for cards and lists."
						class="w-full resize-y rounded-lg border border-line bg-surface px-2.5 py-2 font-prose text-sm text-ink outline-none placeholder:text-ink-faint focus:border-accent"
					></textarea>
				</section>

				<section>
					<h3 class="mb-2 text-xs font-semibold text-ink-muted">
						Status
					</h3>
					<div class="grid grid-cols-2 gap-1.5">
						{#each STATUSES as s (s)}
							<button
								type="button"
								onclick={() => (status = s)}
								aria-pressed={status === s}
								class="flex items-center gap-2 rounded-lg border px-2.5 py-2 text-sm transition-colors
								{status === s
									? 'border-accent bg-accent-soft font-medium text-accent-ink'
									: 'border-line text-ink-muted hover:border-ink-faint hover:text-ink'}"
							>
								<span class="size-1.5 rounded-full {STATUS_DOT[s]}"></span>
								{STATUS_LABELS[s]}
							</button>
						{/each}
					</div>
				</section>

				<section class="grid gap-4">
					<div>
						<h3 class="mb-2 text-xs font-semibold text-ink-muted">
							Type
						</h3>
						<select
							bind:value={type}
							aria-label="Type"
							class="w-full rounded-lg border border-line bg-surface px-2 py-1.5 text-sm text-ink outline-none focus:border-accent"
						>
							{#each ENTITY_TYPES as t (t)}
								<option value={t}>{TYPE_LABELS[t]}</option>
							{/each}
						</select>
					</div>
					<div>
						<h3 class="mb-2 text-xs font-semibold text-ink-muted">
							Parent
						</h3>
						{#if unresolvedParent}
							<p class="text-xs text-ink-muted">Could not load the parent. Reload to change it.</p>
						{:else}
							<EntityPicker bind:selected={parentSel} placeholder="Find a parent…" exclude={[entity.id]} />
						{/if}
					</div>
				</section>

				<section>
					<h3 class="mb-2 text-xs font-semibold text-ink-muted">
						Details
					</h3>
					<div class="flex flex-col gap-1.5">
						{#each metaRows as row, i (i)}
							<div class="flex items-center gap-1.5">
								<input
									bind:value={row.key}
									aria-label="Field name {i + 1}"
									placeholder="Field"
									class="w-2/5 rounded-lg border border-line bg-surface px-2 py-1.5 font-mono text-xs text-ink outline-none placeholder:text-ink-faint focus:border-accent"
								/>
								<input
									bind:value={row.value}
									aria-label="Value for {row.key || i + 1}"
									placeholder="Value"
									class="min-w-0 flex-1 rounded-lg border border-line bg-surface px-2 py-1.5 text-xs text-ink outline-none placeholder:text-ink-faint focus:border-accent"
								/>
								<button
									type="button"
									onclick={() => metaRows.splice(i, 1)}
									class="shrink-0 rounded p-1 text-ink-faint transition-colors hover:text-status-rejected"
									aria-label="Remove field"
								>
									<X class="size-3.5" />
								</button>
							</div>
						{/each}
					</div>
					<div class="mt-2 flex flex-wrap gap-1.5">
						{#each suggestions as key (key)}
							<button
								type="button"
								onclick={() => metaRows.push({ key, value: '' })}
								class="rounded-full border border-dashed border-line px-2 py-0.5 font-mono text-[0.6875rem] text-ink-faint transition-colors hover:border-accent hover:text-accent-ink"
							>
								+ {key}
							</button>
						{/each}
						<button
							type="button"
							onclick={() => metaRows.push({ key: '', value: '' })}
							class="rounded-full border border-dashed border-line px-2 py-0.5 text-[0.6875rem] text-ink-faint transition-colors hover:border-accent hover:text-accent-ink"
						>
							<Plus class="inline size-3" /> Field
						</button>
					</div>
				</section>

				<section>
					<h3 class="mb-2 text-xs font-semibold text-ink-muted">
						Tags
					</h3>
					<TagInput bind:tags />
				</section>

				<section>
					<h3 class="mb-2 text-xs font-semibold text-ink-muted">
						Relationships
					</h3>
					{#if relationships.length}
						<ul class="mb-3 flex flex-col gap-1">
							{#each relationships as rel (rel.id)}
								{@const parts = relParts(rel)}
								<li class="group flex items-center gap-1.5 leading-snug">
									<span class="min-w-0 flex-1">
										<span class="text-ink-faint">{parts.verb}</span>
										{#if parts.other}
											<a
												href="/entities/{parts.other.slug}"
												class="text-accent-ink hover:underline">{parts.other.name}</a
											>
										{:else}
											<span class="text-ink-muted">?</span>
										{/if}
										{#if parts.label}
											<span class="text-xs text-ink-faint">— {parts.label}</span>
										{/if}
									</span>
									<button
										type="button"
										onclick={() => (removal = {
											kind: 'relationships', id: rel.id,
											label: `${parts.verb} ${parts.other?.name ?? 'unknown entity'}`
										})}
										class="shrink-0 rounded p-2 text-ink-faint transition-colors hover:bg-status-rejected/10 hover:text-status-rejected"
										aria-label="Remove relationship"
									>
										<X class="size-3.5" />
									</button>
								</li>
							{/each}
						</ul>
					{/if}
					<div class="flex flex-col gap-1.5 rounded-lg border border-line-soft bg-surface/60 p-2">
						<div class="flex items-center gap-1.5">
							<button
								type="button"
								onclick={() => (relOutgoing = !relOutgoing)}
								title={relOutgoing ? 'This entity is the source' : 'This entity is the target'}
								class="flex shrink-0 items-center gap-1 rounded-lg border border-line px-2 py-1.5 text-xs text-ink-muted transition-colors hover:border-accent hover:text-accent-ink"
							>
								<ArrowRightLeft class="size-3" />
								{relOutgoing ? 'this →' : '→ this'}
							</button>
							<select
								bind:value={relType}
								aria-label="Relationship type"
								class="min-w-0 flex-1 rounded-lg border border-line bg-surface px-2 py-1.5 text-xs text-ink outline-none focus:border-accent"
							>
								{#each RELATIONSHIP_TYPES as rt (rt)}
									<option value={rt}>{RELATIONSHIP_LABELS[rt]}</option>
								{/each}
							</select>
						</div>
						<EntityPicker bind:selected={relTarget} exclude={[entity.id]} />
						<div class="flex items-center gap-1.5">
							<input
								bind:value={relLabel}
								placeholder="label (optional)"
								class="min-w-0 flex-1 rounded-lg border border-line bg-surface px-2 py-1.5 text-xs text-ink outline-none placeholder:text-ink-faint focus:border-accent"
							/>
							<button
								type="button"
								onclick={addRelationship}
								disabled={!relTarget || relBusy}
								class="shrink-0 rounded-lg bg-accent px-2.5 py-1.5 text-xs font-medium text-paper transition-opacity hover:opacity-90 disabled:opacity-40"
							>
								Add
							</button>
						</div>
					</div>
				</section>

				<section>
					<h3 class="mb-2 text-xs font-semibold text-ink-muted">
						Media
					</h3>
					{#if mediaItems.length}
						<div class="mb-2 grid grid-cols-3 gap-2">
							{#each mediaItems as item (item.id)}
								<div class="group relative">
									<img
										src="/api/media/{item.id}/file"
										alt={item.alt_text ?? item.media_type}
										title={item.media_type}
										loading="lazy"
										class="aspect-square w-full rounded-lg border border-line-soft object-cover"
									/>
									<button
										type="button"
										onclick={() => (removal = {
											kind: 'media', id: item.id, label: item.alt_text || item.media_type
										})}
										class="absolute top-1 right-1 rounded-md bg-paper/95 p-1.5 text-ink-muted transition-colors hover:text-status-rejected"
										aria-label="Delete {item.media_type}"
									>
										<X class="size-3.5" />
									</button>
								</div>
							{/each}
						</div>
					{/if}
					<div class="flex items-center gap-1.5">
						<select
							bind:value={mediaType}
							aria-label="Media type"
							class="min-w-0 flex-1 rounded-lg border border-line bg-surface px-2 py-1.5 text-xs text-ink outline-none focus:border-accent"
						>
							{#each MEDIA_TYPES as mt (mt)}
								<option value={mt}>{mt}</option>
							{/each}
						</select>
						<button
							type="button"
							onclick={() => fileInput?.click()}
							disabled={uploading}
							class="flex shrink-0 items-center gap-1.5 rounded-lg border border-line px-2.5 py-1.5 text-xs font-medium text-ink transition-colors hover:border-accent hover:text-accent-ink disabled:opacity-50"
						>
							{#if uploading}
								<LoaderCircle class="size-3.5 animate-spin" />
							{:else}
								<ImagePlus class="size-3.5" />
							{/if}
							Upload
						</button>
						<input
							type="file"
							accept="image/*"
							hidden
							bind:this={fileInput}
							onchange={uploadMedia}
						/>
					</div>
				</section>

				<section>
					<h3 class="mb-2 text-xs font-semibold text-ink-muted">
						Slug
					</h3>
					<div class="flex items-center gap-1.5">
						<input
							bind:value={slugDraft}
							aria-label="Slug"
							class="min-w-0 flex-1 rounded-lg border border-line bg-surface px-2.5 py-1.5 font-mono text-xs text-ink outline-none focus:border-accent"
						/>
						{#if slugDraft.trim() !== entity.slug}
							<button
								type="button"
								onclick={renameSlug}
								disabled={renaming || dirty || saving || !slugDraft.trim()}
								class="shrink-0 rounded-lg border border-line px-2.5 py-1.5 text-xs font-medium text-ink transition-colors hover:border-accent hover:text-accent-ink disabled:opacity-50"
							>
								Rename
							</button>
						{/if}
					</div>
					<p class="mt-1.5 text-xs leading-snug text-ink-faint">
						Save before renaming. References to [[{entity.slug}]] will update across your vault.
					</p>
				</section>

				<RevisionHistory
					entityId={entity.id}
					onrestored={handleRestored}
					canRestore={!dirty && !saving}
					bind:restoring
				/>

				<section class="border-t border-line pt-4">
					<button
						type="button"
						disabled={dirty || saving}
						onclick={() => (removal = { kind: 'entities', id: entity.id, label: name })}
						class="flex items-center gap-1.5 rounded-lg px-2 py-2 text-xs text-status-rejected transition-colors hover:bg-status-rejected/10 disabled:opacity-50"
					>
						<Trash2 class="size-3.5" /> Delete this entity
					</button>
				</section>

				<p class="flex items-center gap-1.5 text-xs text-ink-faint">
					<TypeIcon {type} class="size-3.5" />
					Autosaves 2s after you pause. {modKey}S saves now.
				</p>
			</div>
		</aside>
	</div>
</div>

<AlertDialog.Root
	open={removal !== null}
	onOpenChange={(open) => { if (!open && !deleting) removal = null; }}
>
	<AlertDialog.Portal>
		<AlertDialog.Overlay class="fixed inset-0 z-50 bg-black/40 backdrop-blur-[2px]" />
		<AlertDialog.Content
			class="fixed top-1/2 left-1/2 z-50 max-h-[90dvh] w-[min(26rem,calc(100vw-2rem))] -translate-x-1/2 -translate-y-1/2 animate-rise overflow-y-auto rounded-xl border border-line bg-surface p-6 wrap-anywhere shadow-2xl"
		>
			{#if removal}
				{@const relationship = removal.kind === 'relationships'}
				<AlertDialog.Title class="font-prose text-xl font-semibold text-ink">
					{relationship ? 'Remove relationship' : 'Delete'} “{removal.label}”?
				</AlertDialog.Title>
				{#if removal.kind === 'media'}
					<img src="/api/media/{removal.id}/file" alt={removal.label} class="my-4 max-h-40 rounded-lg" />
				{/if}
				<AlertDialog.Description class="mt-3 text-sm leading-relaxed text-ink-muted">
					{#if removal.kind === 'entities'}
						This permanently deletes this entity, its revisions, relationships and media.
						You can mark it as rejected to keep it in your vault.
					{:else if relationship}
						This removes the connection from both entities. Both entities will stay in the vault.
					{:else}
						This permanently deletes the file from your vault.
					{/if}
				</AlertDialog.Description>
				<div class="mt-6 flex justify-end gap-2">
					<AlertDialog.Cancel
						disabled={deleting}
						class="rounded-lg border border-line px-4 py-2 text-sm text-ink transition-colors hover:bg-inset"
					>
						Cancel
					</AlertDialog.Cancel>
					<button
						type="button"
						disabled={deleting}
						onclick={confirmRemoval}
						class="rounded-lg bg-status-rejected px-4 py-2 text-sm font-medium text-paper transition-opacity hover:opacity-90 disabled:opacity-50"
					>
						{relationship ? 'Remove' : 'Delete'}
					</button>
				</div>
			{/if}
		</AlertDialog.Content>
	</AlertDialog.Portal>
</AlertDialog.Root>

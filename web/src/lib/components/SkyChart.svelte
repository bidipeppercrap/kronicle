<!-- A small celestial chart in the margin, with the compass points picked out in gold. -->
<svg viewBox="0 0 240 186" class="pointer-events-none mx-auto h-full w-full max-w-60" fill="none" stroke="currentColor" stroke-width=".7" aria-hidden="true">
	<g opacity=".48">
		<circle cx="120" cy="93" r="66" />
		<circle cx="120" cy="93" r="61" stroke-dasharray="1 4.32" stroke-width="3" />
		<circle cx="120" cy="93" r="56" />
		<circle cx="120" cy="93" r="40" />
		<ellipse cx="120" cy="93" rx="107" ry="30" transform="rotate(-28 120 93)"/>
		<ellipse cx="120" cy="93" rx="107" ry="30" transform="rotate(28 120 93)"/>
	</g>
	<g transform="translate(120 93)">
		{#each [0, 90, 180, 270] as angle}
			<g transform="rotate({angle})">
				<path d="M0-78 8-8 0 0-8-8Z" />
				<path d="M0-78 8-8 0 0Z" fill="currentColor" />
				<path d="M5-5 36-36 8-5Z" />
				<circle cy="-66" r="2.5" fill="currentColor" />
			</g>
		{/each}
	</g>
	{#each [[41,47,1],[49,136,.7],[199,121,1],[211,62,.6],[81,22,.6],[165,158,.7],[120,93,1.3]] as star}
		<path d="M0-8 1.4-1.4 6 0 1.4 1.4 0 8-1.4 1.4-6 0-1.4-1.4Z" transform="translate({star[0]} {star[1]}) scale({star[2]})" fill="currentColor"/>
	{/each}
</svg>

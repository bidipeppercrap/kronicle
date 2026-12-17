<svg
	aria-hidden="true"
	viewBox="0 0 600 230"
	fill="none"
	stroke="currentColor"
	stroke-linecap="round"
	stroke-linejoin="round"
	stroke-width="1.6"
>
	<circle cx="460" cy="54" r="25" />
	<path d="M229 67q6-1 10 4 3-6 10-7m11-11q5 0 8 3 3-5 8-5" />

	<!-- Distant ridge, the pass and its nearer foothills. -->
	<path opacity=".55" d="M0 165l92-28 33 4 47-26 15 1 40-23 29 16 14-2 15 6M426 99l14 6 27-8 60-30 17 11 14-2 42 22" />
	<path d="M70 185L182 148 237 139 285 113 300 104 317 100 336 81 364 52 390 78 403 80 426 99 442 112 469 119 500 137" />
	<path d="M336 81l17-2 8 5 9-12 14 9 6-3" />
	<path opacity=".65" d="M60 210Q164 170 236 166T368 128Q402 113 426 99" />
	<path d="M169 230Q263 175 353 169T500 137Q558 106 600 110" />
	<path d="M274 230Q361 195 428 199T602 151V232H274" fill="currentColor" fill-opacity=".09" />
	<path d="M413 230Q463 205 531 205T600 197" />
</svg>

<style>
	svg {
		position: absolute;
		z-index: -1;
		right: 0;
		bottom: 0;
		width: 60%;
		color: var(--accent-ink);
		opacity: .65;
		mask-image: linear-gradient(90deg, transparent 19%, black 74%);
	}

	@media (max-width: 47.99rem) {
		svg {
			top: 1rem;
			width: min(60%, 18rem);
			mask-image: linear-gradient(90deg, transparent 12%, black 80%), linear-gradient(0deg, transparent, black 30%);
			mask-composite: intersect;
		}
	}
</style>

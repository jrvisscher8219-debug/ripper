<script lang="ts">
	import {
		ThemeProvider,
		Toaster,
		ConnectivityCheck,
		ThemeMenu,
		FlexWrapper,
		Loader,
		LinkIconButton,
		isAuthenticated,
		getSessionInfo,
		refreshAccessToken
	} from "@davidnet/svelte-ui";
	import { onMount } from "svelte";
	let { children } = $props();
	let fontsLoaded = $state(false);
	import type { SessionInfo } from "$lib/types";
	import { page } from "$app/state";

		let correlationID = crypto.randomUUID();
	let authed = false;
	let si: SessionInfo | null = $state(null);

	// Load fonts in browser
	if (typeof window !== "undefined") {
		document.fonts.ready.then(() => (fontsLoaded = true));
	}

	onMount(async () => {
		const initloader = document.getElementById("initloader");
		if (initloader) initloader.remove();

		try {
			si = await getSessionInfo(correlationID, true);

			if (!(await isAuthenticated(correlationID)) || !si) {
				window.location.href =
					"https://account.davidnet.net/login?redirect=" +
					encodeURIComponent(page.url.toString());
				return;
			}

			if (!si || si.email_verified === 0) {
				window.location.href =
					"https://account.davidnet.net/verify/email/check/" +
					si?.email;
				return;
			}

			authed = true;

			setInterval(() => {
				refreshAccessToken(correlationID, true, false);
			}, 12 * 60 * 1000);
		} catch (e) {
			console.error("Session error:", e);
		}

		if (!authed) {
			window.location.href =
				"https://account.davidnet.net/login?redirect=" +
				encodeURIComponent(page.url.toString());
		}
	});
</script>

<ThemeProvider />
<Toaster />
<ConnectivityCheck />

{#if fontsLoaded}
	<nav id="main-nav">
		<div class="nav-left">
			<LinkIconButton
				icon="apps"
				alt="Davidnet Home"
				href="https://home.davidnet.net"
				appearance="subtle"
			/>
			<a href="/">Publitas Downloader</a>
		</div>
		<div class="nav-center">Davidnet</div>
		<div class="nav-right">
			<ThemeMenu />
		</div>
	</nav>
{/if}

<FlexWrapper
	direction="column"
	height="calc(100vh - 48px);"
	width="100%;"
	justifycontent="center"
	alignitems="center"
>
	{#if fontsLoaded}
		{@render children?.()}
	{:else}z-index
		<Loader />
	{/if}
</FlexWrapper>

<style>
	#main-nav {
		height: 48px;
		width: calc(100% - 3rem);
		display: flex;
		align-items: center;
		justify-content: space-between;
		padding: 0 1.5rem;
		background-color: var(--token-color-surface-raised-normal);
		box-shadow: 0 2px 6px rgba(0, 0, 0, 0.1);
		user-select: none;
		font-weight: 600;
		font-size: 0.9rem;
		position: sticky;
		top: 0;
		z-index: 4;
	}

	#main-nav > div {
		flex: 1;
		display: flex;
		align-items: center;
	}

	.nav-left a {
		text-decoration: none;
		color: var(--token-color-text-default-normal);
		display: flex;
		align-items: center;
		gap: 0.5rem;
	}

	.nav-center {
		justify-content: center;
	}

	.nav-right {
		justify-content: flex-end;
	}
</style>

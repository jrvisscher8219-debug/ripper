
<script lang="ts">
  import { TextField, Button, FlexWrapper, toast } from '@davidnet/svelte-ui';
  import { onMount, afterUpdate } from 'svelte';

  // Publitas state
  let publitasUrl = '';
  let publitasLog: string[] = [];
  let publitasLoading = false;
  let publitasDownload: string | null = null;
  let publitasPre: HTMLPreElement;

  // Noordhoff state
  let noordhoffUrl = '';
  let noordhoffJsonText = '';
  let noordhoffLog: string[] = [];
  let noordhoffLoading = false;
  let noordhoffDownload: string | null = null;
  let noordhoffPre: HTMLPreElement;

  async function runPublitas() {
    if (!publitasUrl) return;
    publitasLoading = true;
    publitasLog = [];
    publitasDownload = null;

    try {
      const res = await fetch('/api/publitas/download', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ url: publitasUrl })
      });

      if (!res.body) {
        toast.error('Geen stream van server');
        publitasLoading = false;
        return;
      }

      const reader = res.body.getReader();
      const decoder = new TextDecoder();
      let uuid: string | null = null;

      while (true) {
        const { value, done } = await reader.read();
        if (done) break;
        const chunk = decoder.decode(value, { stream: true });
        for (const line of chunk.split('\n')) {
          if (!line.trim()) continue;
          publitasLog = [...publitasLog, line];
          if (!uuid) {
            const m = line.match(/DOWNLOAD_ID: (.+)$/);
            if (m) uuid = m[1];
          }
        }
      }

      if (uuid) {
        publitasDownload = `/api/publitas/download/${uuid}`;
        toast.success('Klaar!');
      } else {
        toast.error('Geen download ID gevonden');
      }
    } catch (e) {
      toast.error('Fout bij uitvoeren');
      console.error(e);
    } finally {
      publitasLoading = false;
    }
  }

  async function runNoordhoff() {
    if (!noordhoffUrl && !noordhoffJsonText) return;
    noordhoffLoading = true;
    noordhoffLog = [];
    noordhoffDownload = null;

    try {
      const fd = new FormData();
      if (noordhoffJsonText) fd.append('json', noordhoffJsonText);
      if (noordhoffUrl) fd.append('url', noordhoffUrl);

      const res = await fetch('/api/noordhoff/download', { method: 'POST', body: fd });

      if (!res.body) {
        toast.error('Geen stream van server');
        noordhoffLoading = false;
        return;
      }

      const reader = res.body.getReader();
      const decoder = new TextDecoder();
      let uuid: string | null = null;

      while (true) {
        const { value, done } = await reader.read();
        if (done) break;
        const chunk = decoder.decode(value, { stream: true });
        for (const line of chunk.split('\n')) {
          if (!line.trim()) continue;
          noordhoffLog = [...noordhoffLog, line];
          if (!uuid) {
            const m = line.match(/DOWNLOAD_ID: (.+)$/);
            if (m) uuid = m[1];
          }
        }
      }

      if (uuid) {
        noordhoffDownload = `/api/noordhoff/download/${uuid}`;
        toast.success('Klaar!');
      } else {
        toast.error('Geen download ID gevonden');
      }
    } catch (e) {
      toast.error('Fout bij uitvoeren');
      console.error(e);
    } finally {
      noordhoffLoading = false;
    }
  }

  function scrollToBottom(pre: HTMLPreElement) {
    if (!pre) return;
    pre.scrollTop = pre.scrollHeight;
  }

  afterUpdate(() => {
    scrollToBottom(publitasPre);
    scrollToBottom(noordhoffPre);
  });
</script>

<svelte:head>
  <title>Downloader – Publitas & Noordhoff</title>
</svelte:head>

<FlexWrapper direction="column" gap="1.5rem" style="max-width: 900px; margin: 2rem auto;">
  <h1 class="text-2xl font-bold">Downloader</h1>

  <!-- Publitas -->
  <section class="p-4 rounded-xl shadow">
    <h2 class="text-xl font-semibold mb-2">Publitas</h2>
    <div class="flex gap-2 items-end">
      <TextField label="Publitas URL" placeholder="https://..." bind:value={publitasUrl} style="flex:1" />
      <Button disabled={publitasLoading || !publitasUrl} on:click={runPublitas}>
        {publitasLoading ? 'Bezig…' : 'Start'}
      </Button>
      {#if publitasDownload}
        <a class="underline" href={publitasDownload}>Download ZIP</a>
      {/if}
    </div>
    {#if publitasLog.length}
      <pre bind:this={publitasPre} style="margin-top:1rem; font-family:monospace; height:240px; overflow:auto; padding:1rem; border-radius: 0.75rem; background:#111; color:#eee;">
{#each publitasLog as line}{line}
{/each}
      </pre>
    {/if}
  </section>

  <!-- Noordhoff -->
  <section class="p-4 rounded-xl shadow">
    <h2 class="text-xl font-semibold mb-2">Noordhoff</h2>
    <div class="flex flex-col gap-2">
      <TextField label="JSON URL (optioneel)" placeholder="https://..." bind:value={noordhoffUrl} />
      <TextField label="JSON inhoud (optioneel)" placeholder='{"title":"...","chapters":[...]}' bind:value={noordhoffJsonText} />
      <div class="flex gap-2 items-center">
        <Button disabled={noordhoffLoading || (!noordhoffUrl && !noordhoffJsonText)} on:click={runNoordhoff}>
          {noordhoffLoading ? 'Bezig…' : 'Start'}
        </Button>
        {#if noordhoffDownload}
          <a class="underline" href={noordhoffDownload}>Download ZIP</a>
        {/if}
      </div>
    </div>
    {#if noordhoffLog.length}
      <pre bind:this={noordhoffPre} style="margin-top:1rem; font-family:monospace; height:240px; overflow:auto; padding:1rem; border-radius: 0.75rem; background:#111; color:#eee;">
{#each noordhoffLog as line}{line}
{/each}
      </pre>
    {/if}
  </section>

  <a style="color: red" href="https://davidnet.net/legal/download">Door te downloaden ga je akkoord met de voorwaarden.</a>
</FlexWrapper>

<style>
  .shadow { box-shadow: 0 10px 35px rgba(0,0,0,0.08); }
</style>

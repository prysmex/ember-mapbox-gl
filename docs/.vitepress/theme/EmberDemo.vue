<script setup lang="ts">
import EmberMount from './EmberMount.vue';

defineProps<{
  /** File name in docs/demos without extension, e.g. "add-a-marker" for docs/demos/add-a-marker.gts. */
  name: string;
  /** Height of the demo. A map fills its container, so the container needs one. */
  height?: string;
}>();
</script>

<template>
  <div class="ember-demo" :style="{ height: height ?? '420px' }">
    <ClientOnly>
      <EmberMount :name="name" />
      <template #fallback>
        <div class="ember-demo__placeholder">Loading map…</div>
      </template>
    </ClientOnly>
  </div>
</template>

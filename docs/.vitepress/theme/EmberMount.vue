<script setup lang="ts">
import { onBeforeUnmount, onMounted, ref } from 'vue';

const props = defineProps<{ name: string }>();

const el = ref<HTMLElement>();
const error = ref<string>();
let result: { destroy(): void } | undefined;
let unmounted = false;

// Lazy: each demo (and Ember, and mapbox-gl) is its own chunk, loaded only on pages that show a demo.
const demos = import.meta.glob<{ default: object }>('../../demos/*.{gjs,gts}');

function loaderFor(name: string) {
  return demos[`../../demos/${name}.gts`] ?? demos[`../../demos/${name}.gjs`];
}

onMounted(async () => {
  const load = loaderFor(props.name);
  if (!load) {
    error.value = `No demo named "${props.name}" in docs/demos.`;
    return;
  }
  try {
    const [{ mount }, demo] = await Promise.all([import('./mount-ember'), load()]);
    if (unmounted || !el.value) return;
    const mounted = await mount(demo.default, el.value);
    if (unmounted) mounted.destroy();
    else result = mounted;
  } catch (e) {
    error.value = String(e);
    console.error(e);
  }
});

onBeforeUnmount(() => {
  unmounted = true;
  result?.destroy();
  result = undefined;
});
</script>

<template>
  <div v-if="error" class="ember-demo__error">{{ error }}</div>
  <div v-else ref="el" class="ember-demo__canvas" :data-demo="name"></div>
</template>

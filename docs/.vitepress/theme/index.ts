import DefaultTheme from 'vitepress/theme';
import type { Theme } from 'vitepress';
import EmberDemo from './EmberDemo.vue';
import './custom.css';

export default {
  extends: DefaultTheme,
  enhanceApp({ app }) {
    app.component('EmberDemo', EmberDemo);
  },
} satisfies Theme;

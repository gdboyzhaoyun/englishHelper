<script setup>
import { provide } from 'vue'
import WordLearning from './components/WordLearning.vue'

provide('audioBaseUrl', '/api/gettts?lan=en&spd=3&text=')
</script>

<template>
  <div class="app-container">
    <WordLearning />
  </div>
</template>

<style>
* {
  margin: 0;
  padding: 0;
  box-sizing: border-box;
}

html, body {
  width: 100%;
  min-height: 100vh;
  overflow-x: hidden;
}

body {
  font-family: 'Times New Roman', Georgia, serif;
  background: linear-gradient(180deg, #0f172a 0%, #1e293b 50%, #0f172a 100%);
  min-height: 100vh;
}

.app-container {
  width: 100%;
  max-width: 500px;
  margin: 0 auto;
  min-height: 100vh;
  background: linear-gradient(180deg, #0f172a 0%, #1e293b 50%, #0f172a 100%);
}
</style>

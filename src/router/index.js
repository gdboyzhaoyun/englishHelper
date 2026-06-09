import { createRouter, createWebHistory } from 'vue-router'
import WordLearning from '../components/WordLearning.vue'

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes: [
    {
      path: '/',
      name: 'WordLearning',
      component: WordLearning
    }
  ],
})

export default router

<template>
  <BarreNavigation />

  <main class="accueil">
    <div class="carte bienvenue">
      <h1>Bienvenue sur APONGA</h1>
      <p>Utilisez le menu ci-dessus pour accéder à votre espace.</p>
    </div>
    <template v-if="role === 'administrateur'">
      <IndicateursCles />
      <GraphiquesAccueil />
    </template>

    <TableauRole />

  </main>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { moi, monTableau } from '../services/api.js'
import BarreNavigation from '../components/BarreNavigation.vue'
import IndicateursCles from '@/components/IndicateursCles.vue'
import GraphiquesAccueil from '@/components/GraphiquesAccueil.vue'
import TableauRole from '@/components/TableauRole.vue'

const router = useRouter()
const role = ref(null)

onMounted(async () => {
  try {
    await moi()
    role.value = (await monTableau()).role
  } catch {
    // Pas de session valide : retour à la connexion
    router.push('/connexion')
    role.value = null
  }
})
</script>

<style scoped>
.accueil {
  display: flex;
  flex-direction: column;
  gap: 16px;
  padding: 16px;
  max-width: 1200px;
  margin: 0 auto;
}
.bienvenue {
  max-width: 480px;
}
</style>

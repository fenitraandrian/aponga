<script setup>
import { ref, computed, onMounted } from 'vue'
import BarreNavigation from '../../components/BarreNavigation.vue'
import { listerParametres, modifierParametre } from '../../services/api.js'

const parametres = ref([])
// Dernière valeur connue côté serveur, pour repérer ce qui a été modifié
const originales = ref({})
const erreur = ref('')
const succes = ref('')
const enCours = ref(false)

// Seuls les paramètres dont la valeur a changé
const modifies = computed(() =>
  parametres.value.filter((p) => String(p.valeur) !== String(originales.value[p.cle]))
)

async function charger() {
  const donnees = await listerParametres()
  parametres.value = donnees.parametres
  originales.value = Object.fromEntries(donnees.parametres.map((p) => [p.cle, p.valeur]))
}

async function enregistrerTout() {
  erreur.value = ''
  succes.value = ''

  const aEnvoyer = modifies.value
  if (!aEnvoyer.length) {
    succes.value = 'Aucune modification à enregistrer.'
    return
  }

  enCours.value = true
  const echecs = []
  let reussis = 0

  for (const p of aEnvoyer) {
    try {
      await modifierParametre(p.cle, p.valeur)
      originales.value[p.cle] = p.valeur
      reussis++
    } catch (e) {
      // La valeur reste modifiée à l'écran, pour pouvoir la corriger
      echecs.push(`${p.libelle} : ${e.message}`)
    }
  }

  enCours.value = false
  if (reussis) succes.value = `${reussis} paramètre(s) enregistré(s).`
  if (echecs.length) erreur.value = echecs.join(' ; ')
}

onMounted(() => charger().catch((e) => (erreur.value = e.message)))
</script>

<template>

  <BarreNavigation />

  <main class="page">
    <h1>Paramètres généraux</h1>
    <p v-if="erreur" class="erreur">{{ erreur }}</p>
    <p v-if="succes" class="succes">{{ succes }}</p>

    <form class="formulaire" @submit.prevent="enregistrerTout">
      <label v-for="p in parametres" :key="p.cle" class="champ">
        {{ p.libelle }}
        <input
          v-model="p.valeur"
          :type="p.type === 'entier' ? 'number' : 'text'"
          :min="p.type === 'entier' ? 0 : undefined"
          :class="{ modifie: String(p.valeur) !== String(originales[p.cle]) }"
        />
      </label>

      <button type="submit" :disabled="enCours || !modifies.length">
        {{ enCours ? 'Enregistrement…' : 'Enregistrer les modifications' }}
      </button>
    </form>
  </main>
</template>

<style scoped>
.page { padding: 16px; max-width: 640px; margin: 0 auto; }
.formulaire { display: grid; gap: 14px; }
.champ { display: grid; gap: 4px; }
.modifie { border-color: var(--couleur-principale); background: #eef4ff; }
button { justify-self: start; }
.erreur { color: #b00020; }
.succes { color: #1b7a34; }
</style>

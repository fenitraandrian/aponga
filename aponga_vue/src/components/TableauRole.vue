<script setup>
import { ref, onMounted } from 'vue'
import { monTableau } from '@/services/api.js'

const donnees = ref(null)
const erreur = ref('')

onMounted(async () => {
  try {
    donnees.value = await monTableau()
  } catch {
    erreur.value = 'Impossible de charger votre tableau de bord.'
  }
})

function formaterDate(d) {
  return new Date(d).toLocaleString('fr-FR', { dateStyle: 'short', timeStyle: 'short' })
}
</script>

<template>
  <section v-if="donnees && donnees.role !== 'administrateur' && donnees.role !== 'aucun'">
    <div class="grille">
      <article v-for="c in donnees.cartes" :key="c.libelle" class="carte">
        <span class="libelle">{{ c.libelle }}</span>
        <strong class="valeur">{{ c.valeur }}</strong>
      </article>
    </div>

    <h3>Mes prochaines séances</h3>
    <p v-if="!donnees.prochaines.length">Aucune séance à venir.</p>
    <ul v-else class="prochaines">
      <li v-for="(p, i) in donnees.prochaines" :key="i">
        {{ p.titre }} : {{ formaterDate(p.date) }}
      </li>
    </ul>
  </section>
  <p v-else-if="erreur" class="erreur">{{ erreur }}</p>
</template>

<style scoped>
.grille {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(180px, 1fr));
  gap: 12px;
  margin-bottom: 16px;
}
.carte {
  background: #fff;
  border: 1px solid #e3e6ee;
  border-radius: 8px;
  padding: 14px 16px;
  display: flex;
  flex-direction: column;
  gap: 6px;
}
.libelle { font-size: 0.85rem; color: #555; }
.valeur { font-size: 1.3rem; color: #0b1530; }
h3 { font-size: 1rem; color: #0b1530; }
.erreur { color: #b00020; }
</style>
